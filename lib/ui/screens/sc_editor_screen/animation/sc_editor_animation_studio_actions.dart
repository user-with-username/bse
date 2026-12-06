part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationStudioActionsMixin on _ScEditorScreenStateBase {
  @override
  Color get _animationAccent => widget.theme.textPrimary;

  @override
  Future<void> _showAnimationStudio() async {
    final document = _document;
    final layer = _selectedLayer;
    if (document == null ||
        _clipLoading ||
        layer == null ||
        layer < 0 ||
        layer >= _layers.length) {
      showEditorSnackBar(tr('sc_animationSelectLayer'));
      return;
    }
    if (_playing) _stopPlayback();
    _setActiveDockPanel(null);
    setState(() {
      _animationStudioOpen = true;
      _animationTab = 0;
      _animationStartFrame ??= _frameIndex;
      _animationEndFrame =
          _animationEndFrame != null &&
              _animationEndFrame! > _animationStartFrame!
          ? _animationEndFrame
          : null;
    });
  }
}
