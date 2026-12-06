part of '../sc_editor_screen.dart';

mixin _ScEditorLayerActionsMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _deleteSelectedLayer() async {
    final document = _document;
    final layer = _selectedLayer;
    if (document == null ||
        layer == null ||
        layer < 0 ||
        layer >= _layers.length)
      return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.theme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: widget.theme.border),
        ),
        title: Text(
          tr('sc_deleteObjectTitle'),
          style: TextStyle(
            color: widget.theme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          tr('sc_deleteObjectMessage'),
          style: TextStyle(color: widget.theme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              tr('sc_cancel'),
              style: TextStyle(color: widget.theme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              tr('sc_deleteObject'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        _document == null ||
        _saving ||
        _rendering ||
        _clipLoading) {
      return;
    }
    try {
      final clip = _clipIndex;
      final layerInfo = _layers[layer];
      final creationFrame = _frameIndex
          .clamp(0, document.currentFrameCount(clip) - 1)
          .toInt();
      final frameCountBefore = document.currentFrameCount(clip);
      final layerStates = <_ScFrameLayerSnapshot>[];
      for (var frame = 0; frame < frameCountBefore; frame++) {
        final visible = document.isLayerVisible(clip, frame, layer);

        layerStates.add(
          _ScFrameLayerSnapshot(
            visible: visible,
            transform: document.layerTransform(clip, frame, layer),
            alpha: document.layerAlpha(clip, frame, layer) ?? 100.0,
          ),
        );
      }
      document.deleteLayer(clip, layer);
      _pushEditorHistory(
        tr('sc_deleteObject'),
        undo: () {
          var restoredIndex = document.addLayer(
            clip,
            creationFrame,
            layerInfo.symbolId,
            layerInfo.name,
          );
          if (restoredIndex < 0) throw StateError(tr('sc_errorAddSymbol'));
          while (restoredIndex > layer) {
            final moved = document.moveLayer(clip, restoredIndex, -1);
            if (moved < 0) break;
            restoredIndex = moved;
          }
          final count = math.min(
            frameCountBefore,
            document.currentFrameCount(clip),
          );
          for (var frame = 0; frame < count; frame++) {
            final state = layerStates[frame];
            final visibleNow = document.isLayerVisible(clip, frame, layer);
            if (state.visible) {
              if (!visibleNow)
                document.setLayerVisible(clip, frame, layer, true);
              if (state.transform != null)
                document.setLayerTransform(
                  clip,
                  frame,
                  layer,
                  state.transform!,
                );
              document.setLayerAlpha(clip, frame, layer, state.alpha);
            } else if (state.transform != null) {
              if (!visibleNow)
                document.setLayerVisible(clip, frame, layer, true);
              document.setLayerTransform(clip, frame, layer, state.transform!);
              document.setLayerAlpha(clip, frame, layer, state.alpha);
              document.setLayerVisible(clip, frame, layer, false);
            } else if (visibleNow) {
              document.setLayerVisible(clip, frame, layer, false);
            }
          }
        },
        redo: () => document.deleteLayer(clip, layer),
      );
      await _refreshLayers(keepSelection: false);
      setState(() {
        _selectedLayer = null;
        _transform = null;
        _alpha = 100.0;
      });
      await _renderStage();
      if (mounted) showEditorSnackBar(tr('sc_objectDeleted'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _replaceLayerFromLibrary() async {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    final layerIndex = _selectedLayer;
    if (document == null ||
        layerIndex == null ||
        layerIndex < 0 ||
        layerIndex >= _layers.length)
      return;

    final targetSymbolId = _layers[layerIndex].symbolId;
    final targetSymbol = document.symbolById(targetSymbolId);
    if (targetSymbol == null) {
      showEditorSnackBar(tr('sc_replaceSymbolNotFound'), isError: true);
      return;
    }
    final candidates = document.symbolsOfKind(targetSymbol.kind);
    final excludedIndex = candidates.indexWhere(
      (symbol) => symbol.id == targetSymbolId,
    );
    final candidateCount = candidates.length - (excludedIndex >= 0 ? 1 : 0);

    final selected = await showModalBottomSheet<ScSymbolInfo>(
      context: context,
      backgroundColor: widget.theme.surface,
      sheetAnimationStyle: AnimationStyle.noAnimation,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.68,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('sc_replaceLayerFromLibrary'),
                        style: TextStyle(
                          color: widget.theme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(
                        Icons.close,
                        color: widget.theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    tr('sc_replaceLayerInstanceHint'),
                    style: TextStyle(
                      color: widget.theme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: candidateCount == 0
                    ? Center(
                        child: Text(
                          tr('sc_noReplacementSymbols'),
                          style: TextStyle(color: widget.theme.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: candidateCount,
                        itemExtent: 64,
                        scrollCacheExtent: const ScrollCacheExtent.pixels(320),
                        addAutomaticKeepAlives: false,
                        itemBuilder: (context, index) {
                          final sourceIndex =
                              excludedIndex >= 0 && index >= excludedIndex
                              ? index + 1
                              : index;
                          final symbol = candidates[sourceIndex];
                          return ListTile(
                            leading: Icon(
                              _symbolTypeIcon(symbol),
                              color: widget.theme.textSecondary,
                            ),
                            title: Text(
                              symbol.name,
                              style: TextStyle(color: widget.theme.textPrimary),
                            ),
                            subtitle: Text(
                              '${_symbolTypeLabel(symbol)} · ${tr('sc_id')} ${symbol.id}',
                              style: TextStyle(
                                color: widget.theme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            onTap: () => Navigator.pop(sheetContext, symbol),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted || _saving || _rendering || _clipLoading)
      return;

    await _replaceLayerInstanceSymbol(
      layerIndex,
      targetSymbolId,
      targetSymbol,
      selected,
    );
  }
}
