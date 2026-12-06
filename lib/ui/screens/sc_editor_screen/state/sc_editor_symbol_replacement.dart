part of '../sc_editor_screen.dart';

mixin _ScEditorSymbolReplacementMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _replaceLayerInstanceSymbol(
    int layerIndex,
    int targetSymbolId,
    ScSymbolInfo targetSymbol,
    ScSymbolInfo sourceSymbol,
  ) async {
    final document = _document;
    if (document == null ||
        _saving ||
        _rendering ||
        _clipLoading ||
        layerIndex < 0 ||
        layerIndex >= _layers.length) {
      return;
    }
    if (sourceSymbol.id == targetSymbolId ||
        sourceSymbol.kind != targetSymbol.kind)
      return;
    final clipIndex = _clipIndex;

    try {
      document.replaceLayerSymbol(clipIndex, layerIndex, sourceSymbol.id);
      _pushEditorHistory(
        tr('sc_replaceLayerSymbolHistory'),
        undo: () =>
            document.replaceLayerSymbol(clipIndex, layerIndex, targetSymbolId),
        redo: () =>
            document.replaceLayerSymbol(clipIndex, layerIndex, sourceSymbol.id),
      );
      await _refreshLayers(keepSelection: true);
      await _renderStage();
      if (mounted) {
        showEditorSnackBar(
          tr('sc_layerSymbolReplaced', args: [sourceSymbol.name]),
          actionLabel: tr('sc_undoNow'),
          onAction: _undoEditor,
        );
      }
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
