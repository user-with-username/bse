part of '../sc_editor_screen.dart';

mixin _ScEditorStageObjectSelectionMixin on _ScEditorScreenStateBase {
  @override
  @override
  void _stageLog(String event, [Map<String, Object?> data = const {}]) {
    final buf = StringBuffer('[SCStage][$event]');
    data.forEach((k, v) => buf.write(' $k=$v'));
    debugPrint(buf.toString());
  }

  @override
  int _pickLayerAt(Offset globalPosition) {
    if (_clipLoading || _shapeProcessing || _saving) return -1;
    _stageLog('pick.start', {
      'global': globalPosition,
      'rendering': _rendering,
      'clipLoading': _clipLoading,
      'saving': _saving,
      'layersLoadedClip': _layersLoadedClipIndex,
      'clip': _clipIndex,
      'frame': _frameIndex,
      'selected': _selectedLayer,
    });
    if (_layersLoadedClipIndex != _clipIndex) {
      _pendingLayerPick = globalPosition;
      unawaited(_ensureLayersLoaded(pendingPick: globalPosition));
      return -1;
    }
    final document = _document;
    final image = _stageImage;
    final layerBox = _stageImageKey.currentContext?.findRenderObject();
    if (document == null ||
        image == null ||
        layerBox is! RenderBox ||
        !layerBox.hasSize) {
      _stageLog('pick.no-image', {
        'doc': document != null,
        'image': image != null,
        'box': layerBox is RenderBox,
      });
      return -1;
    }
    final local = layerBox.globalToLocal(globalPosition);
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx > layerBox.size.width ||
        local.dy > layerBox.size.height) {
      _stageLog('pick.outside', {'local': local, 'size': layerBox.size});
      return -1;
    }
    final visualOffset = _stageVisualOffsetNotifier.value;
    final contentPixelX = local.dx - visualOffset.dx;
    final contentPixelY = local.dy - visualOffset.dy;
    final imagePixelX = contentPixelX / layerBox.size.width * image.width;
    final imagePixelY = contentPixelY / layerBox.size.height * image.height;
    final sceneX = _stageOriginX + imagePixelX / _stageRenderScale;
    final sceneY = _stageOriginY + imagePixelY / _stageRenderScale;
    try {
      final layer = document.pickLayerAt(
        _clipIndex,
        _frameIndex,
        sceneX,
        sceneY,
      );
      final sb = layer >= 0
          ? document.layerBounds(_clipIndex, _frameIndex, layer)
          : null;
      _stageLog('pick.hit', {
        'layer': layer,
        'sceneX': sceneX,
        'sceneY': sceneY,
        'renderScale': _stageRenderScale,
        'originX': _stageOriginX,
        'originY': _stageOriginY,
        'img': '${image.width}x${image.height}',
        'bounds': sb?.toString(),
      });
      setState(() {
        if (layer >= 0 && layer < _layers.length) {
          if (_selectedLayer != layer) {
            _animationStartFrame = _animationStudioOpen ? _frameIndex : null;
            _animationEndFrame = null;
          }
          _selectedLayer = layer;
          _transform = document.layerTransform(_clipIndex, _frameIndex, layer);
          _alpha = document.layerAlpha(_clipIndex, _frameIndex, layer) ?? 100.0;
        } else {
          _animationStartFrame = null;
          _animationEndFrame = null;
          _selectedLayer = null;
          _transform = null;
          _alpha = 100.0;
        }
      });
      return layer >= 0 && layer < _layers.length ? layer : -1;
    } catch (e) {
      _stageLog('pick.error', {'error': e.toString()});
      showEditorSnackBar(_localizedError(e), isError: true);
      return -1;
    }
  }

  @override
  Future<void> _showObjectActionSheet(int layerIndex) async {
    final document = _document;
    if (!mounted ||
        document == null ||
        _saving ||
        _rendering ||
        _clipLoading ||
        layerIndex < 0 ||
        layerIndex >= _layers.length) {
      return;
    }
    final symbolId = _layers[layerIndex].symbolId;
    final symbol = document.symbolById(symbolId);
    if (symbol == null) return;
    final replacements = document.symbolsOfKind(symbol.kind);
    final excludedIndex = replacements.indexWhere(
      (item) => item.id == symbol.id,
    );
    final replacementCount = replacements.length - (excludedIndex >= 0 ? 1 : 0);

    try {
      final action = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: widget.theme.surface,
        sheetAnimationStyle: AnimationStyle.noAnimation,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                  child: Row(
                    children: [
                      Icon(
                        _symbolTypeIcon(symbol),
                        color: widget.theme.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          symbol.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.theme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tr('sc_replaceLayerInstanceHint'),
                      style: TextStyle(
                        color: widget.theme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                if (symbol.kind == 0)
                  ListTile(
                    leading: Icon(
                      Icons.photo_library_outlined,
                      color: widget.theme.textPrimary,
                    ),
                    title: Text(
                      tr('sc_importAndReplace'),
                      style: TextStyle(color: widget.theme.textPrimary),
                    ),
                    onTap: () => Navigator.pop(sheetContext, 'image'),
                  ),
                Expanded(
                  child: replacementCount == 0
                      ? Center(
                          child: Text(
                            tr('sc_noReplacementSymbols'),
                            style: TextStyle(color: widget.theme.textSecondary),
                          ),
                        )
                      : ListView.builder(
                          itemCount: replacementCount,
                          itemExtent: 62,
                          scrollCacheExtent: const ScrollCacheExtent.pixels(
                            310,
                          ),
                          addAutomaticKeepAlives: false,
                          itemBuilder: (context, index) {
                            final sourceIndex =
                                excludedIndex >= 0 && index >= excludedIndex
                                ? index + 1
                                : index;
                            final replacement = replacements[sourceIndex];
                            return ListTile(
                              leading: Icon(
                                _symbolTypeIcon(replacement),
                                color: widget.theme.textSecondary,
                              ),
                              title: Text(
                                replacement.name,
                                style: TextStyle(
                                  color: widget.theme.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${tr('sc_id')} ${replacement.id}',
                                style: TextStyle(
                                  color: widget.theme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              onTap: () => Navigator.pop(
                                sheetContext,
                                'symbol:${replacement.id}',
                              ),
                            );
                          },
                        ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(
                    tr('sc_deleteObject'),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'delete'),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted ||
          _saving ||
          _rendering ||
          _clipLoading ||
          _document != document)
        return;
      if (action == 'image') {
        await _importImageFromDevice(replaceSelected: true);
      } else if (action == 'delete') {
        await _deleteSelectedLayer();
      } else if (action != null && action.startsWith('symbol:')) {
        final sourceId = int.tryParse(action.substring('symbol:'.length));
        final sourceSymbol = sourceId == null
            ? null
            : document.symbolById(sourceId);
        if (sourceSymbol != null) {
          await _replaceLayerInstanceSymbol(
            layerIndex,
            symbol.id,
            symbol,
            sourceSymbol,
          );
        }
      }
    } finally {
      _stageLongPressTriggered = false;
    }
  }
}
