part of '../sc_editor_screen.dart';

mixin _ScEditorAddSymbolPanelMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildAddLayerPanelContent() {
    final document = _document;
    if (document == null) return const SizedBox.shrink();
    return Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 7),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _compactCreateButton(
                  icon: Icons.movie_creation_outlined,
                  label: tr('sc_createMovieClip'),
                  enabled: !_rendering && !_clipLoading && !_shapeProcessing,
                  onPressed: () {
                    _setActiveDockPanel(null);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted &&
                          !_rendering &&
                          !_clipLoading &&
                          !_shapeProcessing) {
                        _createMovieClip();
                      }
                    });
                  },
                ),
                _compactCreateButton(
                  icon: Icons.text_fields_rounded,
                  label: tr('sc_createTextField'),
                  enabled: !_rendering && !_clipLoading && !_shapeProcessing,
                  onPressed: () {
                    _setActiveDockPanel(null);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted &&
                          !_rendering &&
                          !_clipLoading &&
                          !_shapeProcessing) {
                        _createTextField();
                      }
                    });
                  },
                ),
                _compactCreateButton(
                  icon: Icons.photo_library_outlined,
                  label: tr('sc_importImage'),
                  enabled: !_rendering && !_clipLoading && !_shapeProcessing,
                  onPressed: () {
                    _setActiveDockPanel(null);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted &&
                          !_rendering &&
                          !_clipLoading &&
                          !_shapeProcessing) {
                        _importImageFromDevice();
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          Divider(height: 1, color: widget.theme.border),
          Expanded(
            child: ValueListenableBuilder<List<ScSymbolInfo>?>(
              valueListenable: _addPanelSymbolsNotifier,
              builder: (context, symbols, child) {
                if (symbols == null) {
                  return Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: widget.theme.textSecondary,
                      ),
                    ),
                  );
                }
                if (symbols.isEmpty) {
                  return Center(
                    child: Text(
                      tr('sc_noSymbolsInLibrary'),
                      style: TextStyle(color: widget.theme.textSecondary),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: symbols.length,
                  itemExtent: 50,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(250),
                  addAutomaticKeepAlives: false,
                  itemBuilder: (context, index) {
                    final symbol = symbols[index];
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        _symbolTypeIcon(symbol),
                        color: widget.theme.textSecondary,
                      ),
                      title: Text(
                        symbol.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.theme.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                      subtitle: Text(
                        '${_symbolTypeLabel(symbol)} · ${tr('sc_id')} ${symbol.id}',
                        style: TextStyle(
                          color: widget.theme.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                      onTap: (_rendering || _clipLoading || _shapeProcessing)
                          ? null
                          : () => unawaited(_addSymbolToStage(symbol)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Future<void> _addSymbolToStage(ScSymbolInfo symbol) async {
    final document = _document;
    if (document == null ||
        _rendering ||
        _clipLoading ||
        _shapeProcessing ||
        _saving)
      return;
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final layersWereLoaded = _layersLoadedClipIndex == clip;
      final index = document.addLayer(clip, frame, symbol.id, symbol.name);
      if (index < 0) throw StateError(tr('sc_errorAddSymbol'));
      _centerLayerOnStage(document, clip, frame, index);
      final after = _captureLayerSnapshot(document, clip, frame, index);
      _pushEditorHistory(
        tr('sc_addLayerFromSymbol'),
        undo: () => document.deleteLayer(clip, index),
        redo: () {
          final restored = document.addLayer(
            clip,
            frame,
            symbol.id,
            symbol.name,
          );
          if (restored < 0) throw StateError(tr('sc_errorAddSymbol'));
          _applyLayerSnapshot(document, clip, frame, restored, after);
        },
      );
      _setActiveDockPanel(null);
      if (layersWereLoaded) {
        final layers = await document.layersForAsync(clip);
        if (!mounted || _document != document || _clipIndex != clip) return;
        _ensureTimelineScrollControllers(layers.length);
        setState(() {
          _layers = layers;
          _layersLoadedClipIndex = clip;
          _selectedLayer = index;
          _transform = document.layerTransform(clip, frame, index);
          _alpha = document.layerAlpha(clip, frame, index) ?? 100.0;
        });
      } else {
        setState(() {
          _selectedLayer = null;
          _transform = null;
          _alpha = 100.0;
        });
      }
      unawaited(_renderStage(maxDimension: 2048));
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
