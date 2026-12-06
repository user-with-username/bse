part of '../sc_editor_screen.dart';

void _disposeScStageImageAfterFrame(ui.Image? image) {
  if (image == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    image.dispose();
  });
}

mixin _ScEditorStageDragOperationsMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _prepareStageDragPreview(int layerIndex, double fitScale) async {
    if (_stageDragPreviewPending ||
        _stageDragPreviewImage != null ||
        _stageDragUnderlayImage != null)
      return;
    final source = _stageImage;
    final bounds = _selectedBoundsInImage();
    final document = _document;
    if (source == null ||
        bounds == null ||
        bounds.isEmpty ||
        document == null) {
      _stageLog('preview.skip', {
        'layer': layerIndex,
        'hasImage': source != null,
        'hasBounds': bounds != null,
        'empty': bounds?.isEmpty,
        'hasDocument': document != null,
      });
      _stageDragPreviewPending = false;
      return;
    }

    final preparationTicket = ++_stageDragPreparationTicket;
    final clipIndex = _clipIndex;
    final frameIndex = _frameIndex;
    _stageDragPreviewPending = true;
    final int left = bounds.left.floor().clamp(0, source.width - 1).toInt();
    final int top = bounds.top.floor().clamp(0, source.height - 1).toInt();
    final int right = bounds.right.ceil().clamp(left + 1, source.width).toInt();
    final int bottom = bounds.bottom
        .ceil()
        .clamp(top + 1, source.height)
        .toInt();
    final int width = (right - left).clamp(1, source.width - left).toInt();
    final int height = (bottom - top).clamp(1, source.height - top).toInt();
    final int maxDragPreviewDimension = _stageQualityDimension
        .clamp(2048, 4096)
        .toInt();
    final previewScale = math.min(
      1.0,
      maxDragPreviewDimension / math.max(width, height),
    );
    final previewWidth = math.max(1, (width * previewScale).round());
    final previewHeight = math.max(1, (height * previewScale).round());
    final sourceRect = Rect.fromLTWH(
      left.toDouble(),
      top.toDouble(),
      width.toDouble(),
      height.toDouble(),
    );
    final displayRect = Rect.fromLTWH(
      left * fitScale,
      top * _stageLastFitScaleY,
      width * fitScale,
      height * _stageLastFitScaleY,
    );

    ui.Image? isolatedImage;
    ui.Image? underlayImage;
    ui.Image? cropped;
    List<ScRenderedTextField> framesTextFieldsForUnderlay =
        const <ScRenderedTextField>[];
    List<ScRenderedTextField> framesTextFieldsForPreview =
        const <ScRenderedTextField>[];
    Map<int, ui.Path> framesMaskPathsForUnderlay = const <int, ui.Path>{};
    Map<int, ui.Path> framesMaskPathsForPreview = const <int, ui.Path>{};
    ui.Picture? picture;
    try {
      final frames = await Future.wait<ScRenderedFrame>([
        document.renderFrameExcludingLayer(
          clipIndex,
          frameIndex,
          layerIndex,
          maxDimension: _stageQualityDimension,
        ),
        document.renderFrameOnlyLayer(
          clipIndex,
          frameIndex,
          layerIndex,
          maxDimension: _stageQualityDimension,
        ),
      ]);
      final underlayFrame = frames[0];
      final isolatedFrame = frames[1];
      underlayImage = underlayFrame.image;
      isolatedImage = isolatedFrame.image;
      framesTextFieldsForUnderlay = underlayFrame.textFields;
      framesTextFieldsForPreview = isolatedFrame.textFields;
      framesMaskPathsForUnderlay = underlayFrame.maskPaths;
      framesMaskPathsForPreview = isolatedFrame.maskPaths;
      if (underlayImage == null || isolatedImage == null) {
        throw StateError('Could not prepare drag underlay');
      }
      if (underlayImage.width != source.width ||
          underlayImage.height != source.height ||
          isolatedImage.width != source.width ||
          isolatedImage.height != source.height) {
        throw StateError('Drag preview frame bounds do not match the stage');
      }

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        isolatedImage,
        sourceRect,
        Rect.fromLTWH(0, 0, previewWidth.toDouble(), previewHeight.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      picture = recorder.endRecording();
      cropped = await picture.toImage(previewWidth, previewHeight);
    } catch (error) {
      _stageLog('preview.error', {
        'layer': layerIndex,
        'error': error.toString(),
      });
      cropped?.dispose();
      underlayImage?.dispose();
      cropped = null;
      underlayImage = null;
    } finally {
      picture?.dispose();
      isolatedImage?.dispose();
    }

    final canFinishPendingDrag =
        _stageDragFinishPending && _selectedLayer == layerIndex;
    final stillCurrent =
        mounted &&
        preparationTicket == _stageDragPreparationTicket &&
        document == _document &&
        clipIndex == _clipIndex &&
        frameIndex == _frameIndex &&
        (_stageDragTargetLayer == layerIndex || canFinishPendingDrag);
    if (!stillCurrent || cropped == null || underlayImage == null) {
      _stageLog('preview.abort', {
        'mounted': mounted,
        'ticket': preparationTicket,
        'currentTicket': _stageDragPreparationTicket,
        'target': _stageDragTargetLayer,
        'layer': layerIndex,
        'finishPending': _stageDragFinishPending,
        'cropped': cropped != null,
        'underlay': underlayImage != null,
      });
      cropped?.dispose();
      underlayImage?.dispose();
      if (preparationTicket == _stageDragPreparationTicket) {
        _stageDragPreviewPending = false;
      }
      return;
    }

    setState(() {
      _stageDragPreviewImage = cropped;
      _stageDragUnderlayImage = underlayImage;
      _stageDragPreviewTextFields = framesTextFieldsForPreview;
      _stageDragUnderlayTextFields = framesTextFieldsForUnderlay;
      _stageDragPreviewMaskPaths = framesMaskPathsForPreview;
      _stageDragUnderlayMaskPaths = framesMaskPathsForUnderlay;
      _stageDragPreviewRect = displayRect;
      _stageDragPreviewPending = false;
    });
    _stageLog('preview.ready', {
      'layer': layerIndex,
      'rect': displayRect,
      'underlay': '${underlayImage.width}x${underlayImage.height}',
    });
  }

  @override
  void _clearStageDragPreview() {
    _stageDragPreparationTicket++;
    _stageDragPreparationFuture = null;
    _stageDragFinishPending = false;
    final image = _stageDragPreviewImage;
    final underlay = _stageDragUnderlayImage;
    _stageDragPreviewImage = null;
    _stageDragUnderlayImage = null;
    _stageDragPreviewRect = null;
    _stageDragPreviewTextFields = null;
    _stageDragUnderlayTextFields = null;
    _stageDragPreviewMaskPaths = const <int, ui.Path>{};
    _stageDragUnderlayMaskPaths = const <int, ui.Path>{};
    _stageDragPreviewPending = false;
    _stageDragDeltaNotifier.value = Offset.zero;
    _stageResizePreviewRectNotifier.value = null;
    _stageResizeHandle = null;
    _stageResizeInitialBoundsInImage = null;
    _stageResizePreviewBoundsInImage = null;
    _stageResizeAnchorInScene = null;
    _disposeScStageImageAfterFrame(image);
    _disposeScStageImageAfterFrame(underlay);
  }

  @override
  void _commitStageObjectResize(
    int layerIndex,
    ScTransform initial,
    double scaleX,
    double scaleY,
    Offset anchor,
  ) {
    final document = _document;
    if (document == null) {
      _clearStageDragPreview();
      return;
    }
    if (!scaleX.isFinite ||
        !scaleY.isFinite ||
        !anchor.dx.isFinite ||
        !anchor.dy.isFinite) {
      _clearStageDragPreview();
      return;
    }

    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final before = _captureLayerSnapshot(document, clip, frame, layerIndex);
      _ensureLayerVisibleAtFrame(layerIndex, frame);
      final sx = scaleX.clamp(0.02, 100.0).toDouble();
      final sy = scaleY.clamp(0.02, 100.0).toDouble();

      final requested = ScTransform(
        a: initial.a * sx,
        b: initial.b * sy,
        c: initial.c * sx,
        d: initial.d * sy,
        x: anchor.dx + (initial.x - anchor.dx) * sx,
        y: anchor.dy + (initial.y - anchor.dy) * sy,
      );
      final updated = _setLayerTransformWithinStage(
        document,
        clip,
        frame,
        layerIndex,
        requested,
      );
      final after = _captureLayerSnapshot(document, clip, frame, layerIndex);
      _pushEditorHistory(
        tr('sc_changeTransform'),
        undo: () =>
            _applyLayerSnapshot(document, clip, frame, layerIndex, before),
        redo: () =>
            _applyLayerSnapshot(document, clip, frame, layerIndex, after),
      );
      _transform = updated;
      _stageCommittedDragDelta = null;
      _stageDragDeltaNotifier.value = Offset.zero;
      unawaited(_renderStage(maxDimension: 2048));
    } catch (error) {
      _stageLog('resize.commit.error', {'error': error.toString()});
      _clearStageDragPreview();
      showEditorSnackBar(_localizedError(error), isError: true);
    }
  }

  @override
  void _toggleTransformRecording() {
    if (_recordTransforms) {
      setState(() => _recordTransforms = false);
      showEditorSnackBar(tr('sc_recordDisabled'));
      return;
    }
    if (_playing) _stopPlayback();
    setState(() => _recordTransforms = true);
    showEditorSnackBar(tr('sc_recordEnabled'));
  }

  @override
  void _commitStageObjectDrag(
    int layerIndex,
    ScTransform initial,
    Offset delta,
    Offset sceneScale,
  ) {
    final document = _document;
    if (document == null) {
      _clearStageDragPreview();
      return;
    }
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final before = _captureLayerSnapshot(document, clip, frame, layerIndex);
      _ensureLayerVisibleAtFrame(layerIndex, frame);
      final requested = initial.withPosition(
        x: initial.x + delta.dx / sceneScale.dx,
        y: initial.y + delta.dy / sceneScale.dy,
      );
      final updated = _setLayerTransformWithinStage(
        document,
        clip,
        frame,
        layerIndex,
        requested,
      );
      final appliedDelta = Offset(
        (updated.x - initial.x) * sceneScale.dx,
        (updated.y - initial.y) * sceneScale.dy,
      );
      _stageLog('commit.start', {
        'layer': layerIndex,
        'clip': clip,
        'frame': frame,
        'delta': delta,
        'sceneScale': '(${sceneScale.dx},${sceneScale.dy})',
        'from': '(${initial.x},${initial.y})',
        'to': '(${updated.x},${updated.y})',
      });
      final readBack = document.layerTransform(clip, frame, layerIndex);
      _stageLog('commit.readback', {
        'read': readBack == null ? null : '(${readBack.x},${readBack.y})',
      });
      final after = _captureLayerSnapshot(document, clip, frame, layerIndex);
      _pushEditorHistory(
        tr('sc_changeTransform'),
        undo: () =>
            _applyLayerSnapshot(document, clip, frame, layerIndex, before),
        redo: () =>
            _applyLayerSnapshot(document, clip, frame, layerIndex, after),
      );
      _transform = updated;
      _stageCommittedDragDelta = appliedDelta;

      _stageDragDeltaNotifier.value = appliedDelta;
      unawaited(_renderStage(maxDimension: 2048));
    } catch (e) {
      _stageLog('commit.error', {'error': e.toString()});
      _clearStageDragPreview();
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
