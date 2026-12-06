part of '../sc_editor_screen.dart';

mixin _ScEditorStageDragRecordingMixin on _ScEditorScreenStateBase {
  Future<void> _finishStageObjectDrag(
    int layerIndex,
    ScTransform initial,
    Offset delta,
    Offset sceneScale, {
    required bool record,
    required List<_StageDragSample> samples,
    required ScFlashDocument? document,
    required int clipIndex,
    required int frameIndex,
    required bool resize,
    double resizeScaleX = 1.0,
    double resizeScaleY = 1.0,
    Offset? resizeAnchor,
  }) async {
    try {
      final preparation = _stageDragPreparationFuture;
      if (preparation != null) {
        try {
          await preparation;
        } catch (error) {
          _stageLog('preview.wait.error', {'error': error.toString()});
        }
      }
      _stageDragPreparationFuture = null;

      while (mounted &&
          document != null &&
          document == _document &&
          _rendering) {
        await Future<void>.delayed(const Duration(milliseconds: 12));
      }
      if (!mounted ||
          document == null ||
          document != _document ||
          clipIndex != _clipIndex ||
          frameIndex != _frameIndex) {
        _clearStageDragPreview();
        return;
      }
      if (resize) {
        final anchor = resizeAnchor;
        if (anchor == null) {
          _clearStageDragPreview();
          return;
        }
        _commitStageObjectResize(
          layerIndex,
          initial,
          resizeScaleX,
          resizeScaleY,
          anchor,
        );
      } else if (record) {
        _commitStageObjectDragRecording(
          layerIndex,
          initial,
          sceneScale,
          samples,
        );
      } else {
        _commitStageObjectDrag(layerIndex, initial, delta, sceneScale);
      }

      while (mounted &&
          document != null &&
          document == _document &&
          _rendering) {
        await Future<void>.delayed(const Duration(milliseconds: 12));
      }
    } finally {
      _stageDragFinishPending = false;
      if (mounted) _stageRevisionNotifier.value++;

      if (_stagePointers.isEmpty) _stageInteractionActive = false;
    }
  }

  @override
  void _stagePointerEnd(PointerEvent event) {
    _stagePointers.remove(event.pointer);
    _stageLongPressTimer?.cancel();
    _stageLongPressTimer = null;
    _stageLongPressLayer = null;
    if (_stagePointers.isEmpty) {
      final wasDrag = _stageDragChanged;
      final wasCancelled = event is PointerCancelEvent;
      final targetLayer = _stageDragTargetLayer;
      final initial = _stageDragInitialTransform;
      final delta = _stageDragDeltaNotifier.value;
      final sceneScale = _stageDragScale;
      final recordThisDrag = _stageDragRecordEnabled;
      final recordStart = _stageDragRecordStart;
      final pointerStart = _stagePointerStartLocal;
      final recordSamples = List<_StageDragSample>.of(_stageDragRecordSamples);
      final resize = _stageResizeHandle != null;
      final resizeInitialBounds = _stageResizeInitialBoundsInImage;
      final resizePreviewBounds = _stageResizePreviewBoundsInImage;
      final resizeAnchor = _stageResizeAnchorInScene;
      final resizeScaleX =
          resize &&
              resizeInitialBounds != null &&
              resizePreviewBounds != null &&
              resizeInitialBounds.width > 0
          ? (resizePreviewBounds.width / resizeInitialBounds.width)
                .clamp(0.02, 100.0)
                .toDouble()
          : 1.0;
      final resizeScaleY =
          resize &&
              resizeInitialBounds != null &&
              resizePreviewBounds != null &&
              resizeInitialBounds.height > 0
          ? (resizePreviewBounds.height / resizeInitialBounds.height)
                .clamp(0.02, 100.0)
                .toDouble()
          : 1.0;
      _stageLog('up', {
        'wasDrag': wasDrag,
        'cancelled': wasCancelled,
        'target': targetLayer,
        'hasInitial': initial != null,
        'delta': delta,
        'sceneScale': sceneScale,
        'selected': _selectedLayer,
        'resize': resize,
        'resizeScale': '($resizeScaleX,$resizeScaleY)',
      });
      if (recordThisDrag &&
          !wasCancelled &&
          pointerStart != null &&
          recordStart != null) {
        final elapsed = event.timeStamp - recordStart;
        final safeElapsed = elapsed < Duration.zero ? Duration.zero : elapsed;
        final rawFinalDelta = event.localPosition - pointerStart;
        final finalDelta = targetLayer != null && sceneScale != null
            ? _clampStageDragDelta(targetLayer, rawFinalDelta, sceneScale)
            : rawFinalDelta;
        if (recordSamples.isEmpty || safeElapsed > recordSamples.last.elapsed) {
          recordSamples.add(_StageDragSample(safeElapsed, finalDelta));
        } else if ((finalDelta - recordSamples.last.delta).distanceSquared >
            0.01) {
          recordSamples.add(
            _StageDragSample(
              recordSamples.last.elapsed + const Duration(microseconds: 1),
              finalDelta,
            ),
          );
        }
      }

      _lastStagePointer = null;
      _stagePointerStartLocal = null;
      _stageDragChanged = false;
      _stageSelectionOnlyGesture = false;
      _stageDragScale = null;
      _stageDragTargetLayer = null;
      _stageDragInitialTransform = null;
      _stageDragRecordEnabled = false;
      _stageDragRecordStart = null;
      _stageDragRecordSamples.clear();

      _stageLongPressTriggered = false;

      if (wasDrag &&
          targetLayer != null &&
          initial != null &&
          sceneScale != null &&
          sceneScale.dx.isFinite &&
          sceneScale.dy.isFinite &&
          sceneScale.dx > 0 &&
          sceneScale.dy > 0 &&
          !(resize && wasCancelled)) {
        _stageDragFinishPending = true;
        _stageRevisionNotifier.value++;
        unawaited(
          _finishStageObjectDrag(
            targetLayer,
            initial,
            delta,
            sceneScale,
            record:
                !resize &&
                recordThisDrag &&
                !wasCancelled &&
                recordSamples.length > 1,
            samples: recordSamples,
            document: _document,
            clipIndex: _clipIndex,
            frameIndex: _frameIndex,
            resize: resize,
            resizeScaleX: resizeScaleX,
            resizeScaleY: resizeScaleY,
            resizeAnchor: resizeAnchor,
          ),
        );
      } else {
        final wasHoldingPlayback = _stageInteractionActive;
        _stageInteractionActive = false;
        if (wasHoldingPlayback) _stageRevisionNotifier.value++;
        _clearStageDragPreview();
      }
    }
  }

  @override
  void _captureStageDragSample(PointerEvent event, Offset delta) {
    final start = _stageDragRecordStart;
    if (!_stageDragRecordEnabled || start == null) return;
    final elapsed = event.timeStamp - start;
    final safeElapsed = elapsed < Duration.zero ? Duration.zero : elapsed;
    final samples = _stageDragRecordSamples;
    if (samples.isNotEmpty && safeElapsed <= samples.last.elapsed) {
      if ((delta - samples.last.delta).distanceSquared > 0.01 &&
          samples.length < 2400) {
        samples.add(
          _StageDragSample(
            samples.last.elapsed + const Duration(microseconds: 1),
            delta,
          ),
        );
      }
      return;
    }
    if (samples.length < 2400) {
      samples.add(_StageDragSample(safeElapsed, delta));
    }
  }

  @override
  Offset _sampleRecordedDelta(List<_StageDragSample> samples, int timeUs) {
    if (samples.isEmpty) return Offset.zero;
    final target = Duration(microseconds: timeUs);
    if (target <= samples.first.elapsed) return samples.first.delta;
    for (var i = 1; i < samples.length; i++) {
      final next = samples[i];
      if (target <= next.elapsed) {
        final previous = samples[i - 1];
        final span = (next.elapsed - previous.elapsed).inMicroseconds;
        final progress = span <= 0
            ? 1.0
            : ((target - previous.elapsed).inMicroseconds / span)
                  .clamp(0.0, 1.0)
                  .toDouble();
        return Offset(
          previous.delta.dx + (next.delta.dx - previous.delta.dx) * progress,
          previous.delta.dy + (next.delta.dy - previous.delta.dy) * progress,
        );
      }
    }
    return samples.last.delta;
  }
}
