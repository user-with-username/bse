part of '../sc_editor_screen.dart';

mixin _ScEditorLayerRenameMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _renameLayer(int layerIndex) async {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    if (document == null || layerIndex < 0 || layerIndex >= _layers.length)
      return;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _ScTextPromptDialog(
        theme: widget.theme,
        title: tr('sc_layerName'),
        hint: tr('sc_name'),
        initialText: _layers[layerIndex].name,
        cancelLabel: tr('sc_cancel'),
        confirmLabel: tr('sc_save'),
      ),
    );
    if (value == null ||
        value.isEmpty ||
        !mounted ||
        _saving ||
        _rendering ||
        _clipLoading ||
        _document != document)
      return;
    try {
      final clip = _clipIndex;
      final previousName = _layers[layerIndex].name;
      if (previousName == value) return;
      document.renameLayer(clip, layerIndex, value);
      _pushEditorHistory(
        tr('sc_renameLayer'),
        undo: () => document.renameLayer(clip, layerIndex, previousName),
        redo: () => document.renameLayer(clip, layerIndex, value),
      );
      await _refreshLayers();
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
