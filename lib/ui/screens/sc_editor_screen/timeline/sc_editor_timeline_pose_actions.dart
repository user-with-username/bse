part of '../sc_editor_screen.dart';

mixin _ScEditorTimelinePoseActionsMixin on _ScEditorScreenStateBase {
  @override
  void _ensureLayerVisibleAtFrame(int layerIndex, int frameIndex) {
    final document = _document;
    if (document == null ||
        layerIndex < 0 ||
        layerIndex >= _layers.length ||
        frameIndex < 0 ||
        frameIndex >= document.currentFrameCount(_clipIndex)) {
      return;
    }
    final visible = document.isLayerVisible(_clipIndex, frameIndex, layerIndex);
    final hasTransform =
        document.layerTransform(_clipIndex, frameIndex, layerIndex) != null;
    if (visible && hasTransform) return;

    ScTransform? inheritedTransform;
    var inheritedAlpha = 100.0;
    for (var frame = frameIndex - 1; frame >= 0; frame--) {
      if (!document.isLayerVisible(_clipIndex, frame, layerIndex)) continue;
      inheritedTransform = document.layerTransform(
        _clipIndex,
        frame,
        layerIndex,
      );
      inheritedAlpha =
          document.layerAlpha(_clipIndex, frame, layerIndex) ?? 100.0;
      if (inheritedTransform != null) break;
    }
    if (inheritedTransform == null) {
      for (
        var frame = frameIndex + 1;
        frame < document.currentFrameCount(_clipIndex);
        frame++
      ) {
        if (!document.isLayerVisible(_clipIndex, frame, layerIndex)) continue;
        inheritedTransform = document.layerTransform(
          _clipIndex,
          frame,
          layerIndex,
        );
        inheritedAlpha =
            document.layerAlpha(_clipIndex, frame, layerIndex) ?? 100.0;
        if (inheritedTransform != null) break;
      }
    }

    if (!visible) {
      document.setLayerVisible(_clipIndex, frameIndex, layerIndex, true);
    }
    if (!hasTransform) {
      document.setLayerTransform(
        _clipIndex,
        frameIndex,
        layerIndex,
        inheritedTransform ?? ScTransform.identity(),
      );
      document.setLayerAlpha(
        _clipIndex,
        frameIndex,
        layerIndex,
        inheritedAlpha,
      );
    }
  }

  @override
  Future<void> _addAnimationPose() async {
    final document = _document;
    final layerIndex = _selectedLayer;
    if (document == null ||
        layerIndex == null ||
        layerIndex < 0 ||
        layerIndex >= _layers.length)
      return;
    if (_playing) _stopPlayback();
    try {
      if (_animationStartFrame == null ||
          _animationEndFrame != null ||
          _animationStartFrame != _frameIndex) {
        _animationStartFrame = _frameIndex;
        _animationEndFrame = null;
      }
      final clip = _clipIndex;
      final startFrame = _frameIndex;
      final startBefore = _captureFrameSnapshot(document, clip, startFrame);
      _ensureLayerVisibleAtFrame(layerIndex, startFrame);
      final startAfter = _captureFrameSnapshot(document, clip, startFrame);
      final nextFrame = document.duplicateFrame(clip, startFrame);
      if (nextFrame < 0) throw StateError(tr('sc_errorDuplicateFrame'));
      final nextSnapshot = _captureFrameSnapshot(document, clip, nextFrame);
      _pushEditorHistory(
        tr('sc_animationAddPose'),
        undo: () {
          document.deleteFrame(clip, nextFrame);
          _applyFrameSnapshot(document, clip, startFrame, startBefore);
        },
        redo: () {
          _applyFrameSnapshot(document, clip, startFrame, startAfter);
          _insertFrameSnapshot(document, clip, nextFrame, nextSnapshot);
        },
      );
      _animationEndFrame = nextFrame;
      setState(() {
        _frameCount = document.currentFrameCount(_clipIndex);
        _frameIndex = nextFrame;
        _selectedLayer = layerIndex;
        _transform = document.layerTransform(_clipIndex, nextFrame, layerIndex);
        _alpha =
            document.layerAlpha(_clipIndex, nextFrame, layerIndex) ?? 100.0;
      });
      await _renderStage(maxDimension: 2048);
      if (mounted)
        showEditorSnackBar(
          tr('sc_animationPoseAdded', args: [(nextFrame + 1).toString()]),
        );
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _showTimelineSheet() async {
    final document = _document;
    if (document == null || document.movieClips.isEmpty) return;
    _dockFrameLabelController ??= TextEditingController();
    _dockFrameLabelController!.text = document.frameLabel(
      _clipIndex,
      _frameIndex,
    );
    _animationStudioOpen = false;
    final opening = _activeDockPanel != 'timeline';
    _setActiveDockPanel(opening ? 'timeline' : null);
    if (opening) unawaited(_ensureLayersLoaded());
  }
}
