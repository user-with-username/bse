part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationTweenCreationMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _createSelectedTween() async {
    final document = _document;
    if (document == null) return;
    final layer = _selectedLayer;
    if (layer == null || layer < 0 || layer >= _layers.length) {
      showEditorSnackBar(tr('sc_selectObjectHint'));
      return;
    }

    final selected = _selectedTimelineFrames.toList()..sort();

    if (selected.length >= 2) {
      setState(() {
        _animationStartFrame = selected.first;
        _animationEndFrame = selected.last;
      });
    } else if (selected.length == 1 || !_hasValidSelectedTweenRange()) {
      final start = (selected.isNotEmpty ? selected.first : _frameIndex)
          .clamp(0, math.max(0, document.currentFrameCount(_clipIndex) - 1))
          .toInt();
      var end = start + 1;
      final beforeStart = _animationStartFrame;
      final beforeEnd = _animationEndFrame;

      final hasUsableNextPose =
          end < document.currentFrameCount(_clipIndex) &&
          document.isLayerVisible(_clipIndex, end, layer) &&
          document.layerTransform(_clipIndex, end, layer) != null;
      if (!hasUsableNextPose) {
        final clip = _clipIndex;
        final inserted = document.duplicateFrame(clip, start);
        if (inserted < 0) {
          showEditorSnackBar(tr('sc_errorDuplicateFrame'), isError: true);
          return;
        }
        end = inserted;
        _pushEditorHistory(
          tr('sc_animationAddPose'),
          undo: () {
            document.deleteFrame(clip, inserted);
            _animationStartFrame = beforeStart;
            _animationEndFrame = beforeEnd;
          },
          redo: () {
            final restored = document.duplicateFrame(clip, start);
            if (restored < 0) throw StateError(tr('sc_errorDuplicateFrame'));
            _animationStartFrame = start;
            _animationEndFrame = restored;
          },
        );
      }
      setState(() {
        _frameCount = document.currentFrameCount(_clipIndex);
        _animationStartFrame = start;
        _animationEndFrame = end;
        _frameIndex = end;
        _animationTab = 1;
        _selectedTimelineFrames.clear();
        _frameSelectionMode = false;
        _frameSelectionAnchor = null;
      });
      await _selectFrame(end);
      if (mounted) showEditorSnackBar(tr('sc_tweenPoseAddedHint'));
      return;
    }

    if (!_hasValidSelectedTweenRange()) {
      showEditorSnackBar(tr('sc_animationNeedTwoPoses'), isError: true);
      return;
    }
    final start = _animationStartFrame!;
    final end = _animationEndFrame!;
    final startTransform = document.layerTransform(_clipIndex, start, layer);
    final endTransform = document.layerTransform(_clipIndex, end, layer);
    final startAlpha = document.layerAlpha(_clipIndex, start, layer) ?? 100.0;
    final endAlpha = document.layerAlpha(_clipIndex, end, layer) ?? 100.0;
    if (startTransform == null || endTransform == null) {
      showEditorSnackBar(tr('sc_animationPoseNotVisible'), isError: true);
      return;
    }
    if (!_animationHasSelectedChanges(
      startTransform,
      endTransform,
      startAlpha,
      endAlpha,
      x: _animationIncludeX,
      y: _animationIncludeY,
      rotation: _animationIncludeRotation,
      scaleX: _animationIncludeScaleX,
      scaleY: _animationIncludeScaleY,
      shear: _animationIncludeShear,
      alpha: _animationIncludeAlpha,
    )) {
      setState(() {
        _animationTab = 1;
        _frameIndex = end;
        _selectedTimelineFrames.clear();
        _frameSelectionMode = false;
        _frameSelectionAnchor = null;
      });
      await _selectFrame(end);
      if (mounted) showEditorSnackBar(tr('sc_tweenMoveEndPoseHint'));
      return;
    }
    final options = _AnimationStudioResult(
      tweenKind: _animationTweenKind,
      ease: _animationEase,
      rotationMode: _animationRotationMode,
      includeX: _animationIncludeX,
      includeY: _animationIncludeY,
      includeRotation: _animationIncludeRotation,
      includeScaleX: _animationIncludeScaleX,
      includeScaleY: _animationIncludeScaleY,
      includeShear: _animationIncludeShear,
      includeAlpha: _animationIncludeAlpha,
      orientToPath: _animationOrientToPath,
      arcAmount: _animationArcAmount,
      easeX1: _animationEaseX1,
      easeY1: _animationEaseY1,
      easeX2: _animationEaseX2,
      easeY2: _animationEaseY2,
    );
    await _applyAnimationTween(options, layer);
  }

  @override
  bool _animationTrackEnabled(int lane) {
    switch (lane) {
      case 0:
        return _animationIncludeX;
      case 1:
        return _animationIncludeY;
      case 2:
        return _animationIncludeRotation;
      case 3:
        return _animationIncludeScaleX;
      case 4:
        return _animationIncludeScaleY;
      case 5:
        return _animationIncludeShear;
      case 6:
        return _animationIncludeAlpha;
      default:
        return false;
    }
  }
}
