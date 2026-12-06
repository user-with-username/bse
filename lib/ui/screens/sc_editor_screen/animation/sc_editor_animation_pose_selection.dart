part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationPoseSelectionMixin on _ScEditorScreenStateBase {
  @override
  void _setAnimationPose({required bool start, int? frame}) {
    final document = _document;
    final layer = _selectedLayer;
    if (document == null || layer == null) return;
    final targetFrame = frame ?? _frameIndex;
    if (targetFrame < 0 || targetFrame >= _frameCount) return;
    try {
      final clip = _clipIndex;
      final beforeVisibility = _captureLayerSnapshot(
        document,
        clip,
        targetFrame,
        layer,
      );
      _ensureLayerVisibleAtFrame(layer, targetFrame);
      final afterVisibility = _captureLayerSnapshot(
        document,
        clip,
        targetFrame,
        layer,
      );
      if (!beforeVisibility.visible && afterVisibility.visible) {
        _pushEditorHistory(
          tr('sc_changeVisibility'),
          undo: () => _applyLayerSnapshot(
            document,
            clip,
            targetFrame,
            layer,
            beforeVisibility,
          ),
          redo: () => _applyLayerSnapshot(
            document,
            clip,
            targetFrame,
            layer,
            afterVisibility,
          ),
        );
      }
      setState(() {
        if (start) {
          _animationStartFrame = targetFrame;
          if (_animationEndFrame != null &&
              _animationEndFrame! <= targetFrame) {
            _animationEndFrame = null;
          }
        } else {
          if (_animationStartFrame == null ||
              _animationStartFrame! >= targetFrame) {
            _animationStartFrame = targetFrame > 0
                ? targetFrame - 1
                : targetFrame;
          }
          if (_animationStartFrame == targetFrame) {
            _animationEndFrame = null;
          } else {
            _animationEndFrame = targetFrame;
          }
        }
      });
      if (targetFrame == _frameIndex) {
        _transform = document.layerTransform(_clipIndex, targetFrame, layer);
        _alpha = document.layerAlpha(_clipIndex, targetFrame, layer) ?? 100.0;
        unawaited(_renderStage(maxDimension: 2048));
      } else {
        unawaited(_selectFrame(targetFrame));
      }
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  bool _hasValidSelectedTweenRange() {
    final document = _document;
    final layer = _selectedLayer;
    final start = _animationStartFrame;
    final end = _animationEndFrame;
    if (document == null ||
        layer == null ||
        start == null ||
        end == null ||
        start < 0 ||
        end <= start ||
        end >= _frameCount ||
        layer < 0 ||
        layer >= _layers.length) {
      return false;
    }
    return document.isLayerVisible(_clipIndex, start, layer) &&
        document.isLayerVisible(_clipIndex, end, layer) &&
        document.layerTransform(_clipIndex, start, layer) != null &&
        document.layerTransform(_clipIndex, end, layer) != null;
  }
}
