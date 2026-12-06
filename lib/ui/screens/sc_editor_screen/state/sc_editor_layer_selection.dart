part of '../sc_editor_screen.dart';

mixin _ScEditorLayerSelectionMixin on _ScEditorScreenStateBase {
  @override
  void _selectLayer(int index) {
    final document = _document;
    if (document == null) return;
    if (_saving || _rendering || _clipLoading) {
      _stageLog('select.blocked', {
        'index': index,
        'saving': _saving,
        'rendering': _rendering,
        'clipLoading': _clipLoading,
        'layers': _layers.length,
      });
      return;
    }
    if (index < 0 || index >= _layers.length) {
      _stageLog('select.out-of-range', {
        'index': index,
        'layers': _layers.length,
      });
      return;
    }
    setState(() {
      if (_selectedLayer != index) {
        _animationStartFrame = _animationStudioOpen ? _frameIndex : null;
        _animationEndFrame = null;
      }
      _selectedLayer = index;
      _transform = document.layerTransform(_clipIndex, _frameIndex, index);
      _alpha = document.layerAlpha(_clipIndex, _frameIndex, index) ?? 100.0;
    });
    _stageLog('select.ok', {'index': index});
  }
}
