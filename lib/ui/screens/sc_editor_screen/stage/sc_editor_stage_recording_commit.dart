part of '../sc_editor_screen.dart';

mixin _ScEditorStageRecordingCommitMixin on _ScEditorScreenStateBase {
  @override
  void _commitStageObjectDragRecording(
    int layerIndex,
    ScTransform initial,
    Offset sceneScale,
    List<_StageDragSample> samples,
  ) {
    final document = _document;
    if (document == null) {
      _clearStageDragPreview();
      return;
    }
    final fps = document.currentFrameRate(_clipIndex).clamp(1, 120).toInt();
    var durationUs = samples.last.elapsed.inMicroseconds;
    final frameDurationUs = (1000000 / fps).round();
    if (durationUs < frameDurationUs) durationUs = frameDurationUs;
    final frameCount = ((durationUs * fps + 999999) ~/ 1000000)
        .clamp(1, 600)
        .toInt();
    final originalFrame = _frameIndex;
    final originalFrameCount = document.currentFrameCount(_clipIndex);
    var previousFrame = originalFrame;
    var addedFrames = 0;
    ScTransform? lastTransform;

    try {
      for (var i = 1; i <= frameCount; i++) {
        final sampleTimeUs = (i * durationUs / frameCount).round();
        final pointerDelta = _sampleRecordedDelta(samples, sampleTimeUs);
        final transform = initial.withPosition(
          x: initial.x + pointerDelta.dx / sceneScale.dx,
          y: initial.y + pointerDelta.dy / sceneScale.dy,
        );
        final newFrame = document.duplicateFrame(_clipIndex, previousFrame);
        if (newFrame < 0) throw StateError(tr('sc_errorDuplicateFrame'));
        addedFrames++;
        final constrained = _setLayerTransformWithinStage(
          document,
          _clipIndex,
          newFrame,
          layerIndex,
          transform,
        );
        previousFrame = newFrame;
        lastTransform = constrained;
      }

      final recordedTransforms = <ScTransform>[];
      for (var frame = originalFrame + 1; frame <= previousFrame; frame++) {
        final transform = document.layerTransform(
          _clipIndex,
          frame,
          layerIndex,
        );
        if (transform == null)
          throw StateError(tr('sc_tweenWriteVerificationFailed'));
        recordedTransforms.add(transform);
      }
      final clip = _clipIndex;
      _pushEditorHistory(
        tr('sc_recordMotion'),
        undo: () {
          while (document.currentFrameCount(clip) > originalFrameCount) {
            document.deleteFrame(clip, originalFrame + 1);
          }
        },
        redo: () {
          var previous = originalFrame;
          for (final transform in recordedTransforms) {
            final inserted = document.duplicateFrame(clip, previous);
            if (inserted < 0) throw StateError(tr('sc_errorDuplicateFrame'));
            document.setLayerTransform(clip, inserted, layerIndex, transform);
            previous = inserted;
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _frameCount = document.currentFrameCount(_clipIndex);
        _frameIndex = previousFrame;
        _transform = lastTransform;
        _justRecordedAnimation = true;
      });
      unawaited(_refreshLayers());
      _clearStageDragPreview();
      unawaited(_renderStage(maxDimension: 2048));
      showEditorSnackBar(
        tr('sc_recordedFrames', args: [addedFrames.toString()]),
      );
    } catch (e) {
      for (var i = 0; i < addedFrames; i++) {
        try {
          document.deleteFrame(_clipIndex, originalFrame + 1);
        } catch (_) {
          break;
        }
      }
      if (mounted) {
        setState(() {
          _frameCount = document.currentFrameCount(_clipIndex);
          _frameIndex = originalFrame.clamp(0, _frameCount - 1).toInt();
        });
        unawaited(_refreshLayers());
        _clearStageDragPreview();
        unawaited(_renderStage(maxDimension: 2048));
        showEditorSnackBar(_localizedError(e), isError: true);
      }
    }
  }
}
