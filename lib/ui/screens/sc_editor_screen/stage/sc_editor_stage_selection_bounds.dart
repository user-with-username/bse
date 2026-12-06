part of '../sc_editor_screen.dart';

mixin _ScEditorStageSelectionBoundsMixin on _ScEditorScreenStateBase {
  void _scheduleStageViewportAspectUpdate(double aspect) {
    if (!aspect.isFinite || aspect <= 0.01) return;
    final document = _document;
    if (document == null) return;

    if (_stageViewportAspectDocument == document) return;
    if (_pendingStageViewportAspectDocument == document &&
        _pendingStageViewportAspect != null) {
      return;
    }
    _pendingStageViewportAspectDocument = document;
    _pendingStageViewportAspect = aspect;
    if (_stageViewportAspectUpdateScheduled ||
        _stageViewportAspectUpdateRunning)
      return;
    _stageViewportAspectUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _stageViewportAspectUpdateScheduled = false;
      unawaited(_flushStageViewportAspectUpdates());
    });
  }

  Future<void> _flushStageViewportAspectUpdates() async {
    if (_stageViewportAspectUpdateRunning) return;
    _stageViewportAspectUpdateRunning = true;
    try {
      while (mounted) {
        final document = _pendingStageViewportAspectDocument;
        final aspect = _pendingStageViewportAspect;
        _pendingStageViewportAspectDocument = null;
        _pendingStageViewportAspect = null;
        if (document == null || aspect == null || document != _document) break;

        if (_stageViewportAspectDocument == document) continue;
        try {
          await document.setStageViewportAspect(aspect);
        } catch (error) {
          _stageLog('stage.aspect.error', {'error': error.toString()});
          continue;
        }
        if (!mounted || document != _document) continue;
        _stageViewportAspectDocument = document;
        _stageViewportAspect = aspect;

        while (mounted && document == _document && _renderJobActive) {
          await Future<void>.delayed(const Duration(milliseconds: 12));
        }
        if (!mounted || document != _document) continue;
        _stageViewportAspectChangePending = true;
        _stageVisualOffsetNotifier.value = Offset.zero;
        await _renderStage(maxDimension: 2048);
      }
    } finally {
      _stageViewportAspectUpdateRunning = false;
      if (mounted &&
          _pendingStageViewportAspect != null &&
          !_stageViewportAspectUpdateScheduled) {
        _stageViewportAspectUpdateScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _stageViewportAspectUpdateScheduled = false;
          unawaited(_flushStageViewportAspectUpdates());
        });
      }
    }
  }

  @override
  Rect? _stageSceneBounds() {
    final document = _document;
    if (document != null) {
      final nativeBounds = document.stageBounds(_clipIndex);
      if (nativeBounds != null && !nativeBounds.isEmpty) return nativeBounds;
    }
    final image = _stageImage;
    final scale = _stageRenderScale;
    if (image == null || !scale.isFinite || scale <= 0) return null;
    final width = image.width / scale;
    final height = image.height / scale;
    if (!width.isFinite ||
        !height.isFinite ||
        width <= 0 ||
        height <= 0 ||
        !_stageOriginX.isFinite ||
        !_stageOriginY.isFinite) {
      return null;
    }
    return Rect.fromLTWH(_stageOriginX, _stageOriginY, width, height);
  }

  @override
  ScTransform _setLayerTransformWithinStage(
    ScFlashDocument document,
    int clipIndex,
    int frameIndex,
    int layerIndex,
    ScTransform transform,
  ) {
    document.setLayerTransform(clipIndex, frameIndex, layerIndex, transform);

    transform =
        document.layerTransform(clipIndex, frameIndex, layerIndex) ?? transform;
    final stage = _stageSceneBounds();
    if (stage == null) return transform;
    var bounds = document.layerBounds(clipIndex, frameIndex, layerIndex);
    if (bounds == null || bounds.isEmpty) return transform;

    if (bounds.width > stage.width || bounds.height > stage.height) {
      final fitScale =
          math
              .min(stage.width / bounds.width, stage.height / bounds.height)
              .toDouble() *
          0.98;
      if (fitScale.isFinite && fitScale > 0 && fitScale < 0.9999) {
        transform = ScTransform(
          a: transform.a * fitScale,
          b: transform.b * fitScale,
          c: transform.c * fitScale,
          d: transform.d * fitScale,
          x: transform.x,
          y: transform.y,
        );
        document.setLayerTransform(
          clipIndex,
          frameIndex,
          layerIndex,
          transform,
        );
        transform =
            document.layerTransform(clipIndex, frameIndex, layerIndex) ??
            transform;
        bounds = document.layerBounds(clipIndex, frameIndex, layerIndex);
        if (bounds == null || bounds.isEmpty) return transform;
      }
    }

    double dx = 0;
    double dy = 0;
    if (bounds.width >= stage.width) {
      dx = stage.center.dx - bounds.center.dx;
    } else if (bounds.left < stage.left) {
      dx = stage.left - bounds.left;
    } else if (bounds.right > stage.right) {
      dx = stage.right - bounds.right;
    }
    if (bounds.height >= stage.height) {
      dy = stage.center.dy - bounds.center.dy;
    } else if (bounds.top < stage.top) {
      dy = stage.top - bounds.top;
    } else if (bounds.bottom > stage.bottom) {
      dy = stage.bottom - bounds.bottom;
    }

    if (dx.abs() < 0.0001 && dy.abs() < 0.0001) return transform;
    final constrained = transform.withPosition(
      x: transform.x + dx,
      y: transform.y + dy,
    );
    document.setLayerTransform(clipIndex, frameIndex, layerIndex, constrained);
    return document.layerTransform(clipIndex, frameIndex, layerIndex) ??
        constrained;
  }

  @override
  void _centerLayerOnStage(
    ScFlashDocument document,
    int clipIndex,
    int frameIndex,
    int layerIndex,
  ) {
    final stage = _stageSceneBounds();
    if (stage == null) return;
    var transform =
        document.layerTransform(clipIndex, frameIndex, layerIndex) ??
        ScTransform.identity();
    var bounds = document.layerBounds(clipIndex, frameIndex, layerIndex);
    if (bounds == null || bounds.isEmpty) return;

    final fitScale = math
        .min(
          1.0,
          math.min(stage.width / bounds.width, stage.height / bounds.height) *
              0.98,
        )
        .toDouble();
    if (fitScale.isFinite && fitScale > 0 && fitScale < 0.9999) {
      transform = ScTransform(
        a: transform.a * fitScale,
        b: transform.b * fitScale,
        c: transform.c * fitScale,
        d: transform.d * fitScale,
        x: transform.x,
        y: transform.y,
      );
      document.setLayerTransform(clipIndex, frameIndex, layerIndex, transform);
      transform =
          document.layerTransform(clipIndex, frameIndex, layerIndex) ??
          transform;
      bounds = document.layerBounds(clipIndex, frameIndex, layerIndex);
      if (bounds == null || bounds.isEmpty) return;
    }

    final centered = transform.withPosition(
      x: transform.x + stage.center.dx - bounds.center.dx,
      y: transform.y + stage.center.dy - bounds.center.dy,
    );
    _setLayerTransformWithinStage(
      document,
      clipIndex,
      frameIndex,
      layerIndex,
      centered,
    );
  }

  @override
  Offset _clampStageDragDelta(int layerIndex, Offset delta, Offset sceneScale) {
    if (!sceneScale.dx.isFinite ||
        !sceneScale.dy.isFinite ||
        sceneScale.dx <= 0 ||
        sceneScale.dy <= 0)
      return delta;
    final document = _document;
    final stage = _stageSceneBounds();
    if (document == null ||
        stage == null ||
        layerIndex < 0 ||
        layerIndex >= _layers.length) {
      return delta;
    }
    final bounds = document.layerBounds(_clipIndex, _frameIndex, layerIndex);
    if (bounds == null || bounds.isEmpty) return delta;

    final requested = Offset(
      delta.dx / sceneScale.dx,
      delta.dy / sceneScale.dy,
    );
    double dx = requested.dx;
    double dy = requested.dy;
    final movedLeft = bounds.left + dx;
    final movedRight = bounds.right + dx;
    final movedTop = bounds.top + dy;
    final movedBottom = bounds.bottom + dy;
    if (bounds.width >= stage.width) {
      dx = stage.center.dx - bounds.center.dx;
    } else if (movedLeft < stage.left) {
      dx += stage.left - movedLeft;
    } else if (movedRight > stage.right) {
      dx += stage.right - movedRight;
    }
    if (bounds.height >= stage.height) {
      dy = stage.center.dy - bounds.center.dy;
    } else if (movedTop < stage.top) {
      dy += stage.top - movedTop;
    } else if (movedBottom > stage.bottom) {
      dy += stage.bottom - movedBottom;
    }
    return Offset(dx * sceneScale.dx, dy * sceneScale.dy);
  }

  @override
  ui.Rect? _selectedBoundsInImage() {
    if (_clipLoading || _pendingPreviewPlayback) return null;
    final document = _document;
    final layer = _selectedLayer;
    if (document == null ||
        layer == null ||
        layer < 0 ||
        layer >= _layers.length) {
      _stageLastSelectionBoundsInImage = null;
      _stageLastSelectionDocument = null;
      _stageLastSelectionClipIndex = -1;
      _stageLastSelectionFrameIndex = -1;
      _stageLastSelectionLayerIndex = -1;
      _stageLastSelectionImageRevision = -1;
      return null;
    }

    final hasDisplayedImage =
        _stageImage != null &&
        _stageImageClipIndex == _clipIndex &&
        _stageImageFrameIndex >= 0;
    final displayedFrame = hasDisplayedImage
        ? _stageImageFrameIndex
        : _frameIndex;
    final cacheMatchesSelection =
        _stageLastSelectionBoundsInImage != null &&
        _stageLastSelectionDocument == document &&
        _stageLastSelectionClipIndex == _clipIndex &&
        _stageLastSelectionLayerIndex == layer;
    final cacheMatchesDisplayedImage =
        cacheMatchesSelection &&
        _stageLastSelectionFrameIndex == displayedFrame &&
        _stageLastSelectionImageRevision == _stageImageRevision;

    final currentRenderHasNotReplacedImage =
        _rendering && _stageImageRevision == _stageRenderImageRevisionAtStart;
    if (currentRenderHasNotReplacedImage) {
      if (_playing && cacheMatchesSelection) {
        return _stageLastSelectionBoundsInImage;
      }
      return cacheMatchesDisplayedImage
          ? _stageLastSelectionBoundsInImage
          : null;
    }

    final bounds = document.layerFrameBounds(_clipIndex, displayedFrame, layer);
    if (bounds == null || bounds.isEmpty) {
      if (_playing && cacheMatchesSelection) {
        return _stageLastSelectionBoundsInImage;
      }
      _stageLastSelectionBoundsInImage = null;
      _stageLastSelectionDocument = document;
      _stageLastSelectionClipIndex = _clipIndex;
      _stageLastSelectionFrameIndex = displayedFrame;
      _stageLastSelectionLayerIndex = layer;
      _stageLastSelectionImageRevision = _stageImageRevision;
      return null;
    }

    final left = (bounds.left - _stageOriginX) * _stageRenderScale;
    final top = (bounds.top - _stageOriginY) * _stageRenderScale;
    final right = (bounds.right - _stageOriginX) * _stageRenderScale;
    final bottom = (bounds.bottom - _stageOriginY) * _stageRenderScale;
    final coordinates = <double>[left, top, right, bottom];
    if (!coordinates.every((value) => value.isFinite)) return null;
    final result = ui.Rect.fromLTRB(left, top, right, bottom);
    _stageLastSelectionBoundsInImage = result;
    _stageLastSelectionDocument = document;
    _stageLastSelectionClipIndex = _clipIndex;
    _stageLastSelectionFrameIndex = displayedFrame;
    _stageLastSelectionLayerIndex = layer;
    _stageLastSelectionImageRevision = _stageImageRevision;
    return result;
  }
}
