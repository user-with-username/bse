part of '../sc_editor_screen.dart';

mixin _ScEditorStagePointerGesturesMixin on _ScEditorScreenStateBase {
  void _holdPlaybackForStageInteraction() {
    if (!_playing) return;
    final document = _document;
    final displayedFrame = _stageImageFrameIndex;
    if (document == null ||
        _stageImageClipIndex != _clipIndex ||
        displayedFrame < 0 ||
        displayedFrame >= _frameCount) {
      return;
    }

    if (_frameIndex != displayedFrame) {
      _renderTicket++;
      _renderQueued = false;
      _queuedRenderMaxDimension = null;
      _queuedRenderStopPlaybackOnError = false;
      _queuedRenderInvalidateFrameCache = false;
      setState(() {
        _frameIndex = displayedFrame;
        _transform = _selectedLayer == null
            ? null
            : document.layerTransform(
                _clipIndex,
                displayedFrame,
                _selectedLayer!,
              );
        _alpha = _selectedLayer == null
            ? 100.0
            : (document.layerAlpha(
                    _clipIndex,
                    displayedFrame,
                    _selectedLayer!,
                  ) ??
                  100.0);
      });
    }
    _stageInteractionActive = true;
  }

  _StageResizeHandle? _hitStageResizeHandle(
    Offset globalPosition,
    double fitScale,
  ) {
    if (fitScale <= 0 || _selectedLayer == null) return null;
    final imageBounds = _selectedBoundsInImage();
    final layerBox = _stageImageKey.currentContext?.findRenderObject();
    if (imageBounds == null ||
        imageBounds.isEmpty ||
        layerBox is! RenderBox ||
        !layerBox.hasSize) {
      return null;
    }

    final pointerInChild =
        layerBox.globalToLocal(globalPosition) -
        _stageVisualOffsetNotifier.value;
    final zoom = _stageTransformController.value
        .getMaxScaleOnAxis()
        .clamp(0.01, 100.0)
        .toDouble();
    final hitRadius = 18.0 / zoom;
    final bounds = Rect.fromLTRB(
      imageBounds.left * fitScale,
      imageBounds.top * fitScale,
      imageBounds.right * fitScale,
      imageBounds.bottom * fitScale,
    ).inflate(1.5);

    final handles = <_StageResizeHandle, Offset>{
      _StageResizeHandle.topLeft: bounds.topLeft,
      _StageResizeHandle.topRight: bounds.topRight,
      _StageResizeHandle.bottomLeft: bounds.bottomLeft,
      _StageResizeHandle.bottomRight: bounds.bottomRight,
    };
    for (final entry in handles.entries) {
      if ((pointerInChild - entry.value).distance <= hitRadius) {
        return entry.key;
      }
    }
    return null;
  }

  Offset _stageResizeAnchor(Rect bounds, _StageResizeHandle handle) {
    switch (handle) {
      case _StageResizeHandle.topLeft:
        return bounds.bottomRight;
      case _StageResizeHandle.topRight:
        return bounds.bottomLeft;
      case _StageResizeHandle.bottomLeft:
        return bounds.topRight;
      case _StageResizeHandle.bottomRight:
        return bounds.topLeft;
    }
  }

  @override
  void _stagePointerDown(PointerDownEvent event, double fitScale) {
    if ((_rendering && !_playing) ||
        _clipLoading ||
        _saving ||
        _shapeProcessing ||
        _pendingPreviewPlayback ||
        _stageDragFinishPending)
      return;

    if (_document != null &&
        (_stageViewportAspectDocument != _document ||
            _stageViewportAspectUpdateRunning ||
            _stageViewportAspectUpdateScheduled ||
            _pendingStageViewportAspect != null)) {
      return;
    }
    if (_playing) {
      _holdPlaybackForStageInteraction();
      if (!_stageInteractionActive) return;
    }

    final requestedResizeHandle = _hitStageResizeHandle(
      event.position,
      fitScale,
    );
    _stagePointers.add(event.pointer);
    if (_stagePointers.length == 1) {
      _lastStagePointer = event.localPosition;
      _stagePointerStartLocal = event.localPosition;
      _stageDragChanged = false;
      _stageDragScale = null;
      _stageDragDeltaNotifier.value = Offset.zero;
      _clearStageDragPreview();
      final previouslySelectedLayer = _selectedLayer;
      final pickedLayer = requestedResizeHandle != null
          ? (previouslySelectedLayer ?? -1)
          : _pickLayerAt(event.position);
      var activeResizeHandle = requestedResizeHandle;
      _stageLog('down', {
        'picked': pickedLayer,
        'prev': previouslySelectedLayer,
        'resizeHandle': activeResizeHandle?.name,
        'fitScale': fitScale,
      });
      final canStartTransform =
          pickedLayer >= 0 && previouslySelectedLayer == pickedLayer;
      _stageSelectionOnlyGesture = pickedLayer >= 0 && !canStartTransform;
      _stageDragRecordEnabled =
          _recordTransforms && canStartTransform && activeResizeHandle == null;
      _stageDragRecordStart = event.timeStamp;
      _stageDragRecordSamples
        ..clear()
        ..add(const _StageDragSample(Duration.zero, Offset.zero));
      _stageDragTargetLayer = canStartTransform ? pickedLayer : null;
      final document = _document;
      ScTransform? initialTransform;
      if (canStartTransform && document != null) {
        initialTransform = document.layerTransform(
          _clipIndex,
          _frameIndex,
          pickedLayer,
        );
        _stageLog('down.initial', {
          'nullBeforeEnsure': initialTransform == null,
        });
        if (initialTransform == null) {
          _ensureLayerVisibleAtFrame(pickedLayer, _frameIndex);
          initialTransform =
              document.layerTransform(_clipIndex, _frameIndex, pickedLayer) ??
              ScTransform.identity();
        }
      }
      _stageDragInitialTransform = initialTransform;

      if (canStartTransform && activeResizeHandle != null && document != null) {
        final imageBounds = _selectedBoundsInImage();
        if (imageBounds == null || imageBounds.isEmpty) {
          activeResizeHandle = null;
        } else {
          final resizeHandle = activeResizeHandle;
          if (resizeHandle != null) {
            final sceneBounds =
                document.layerFrameBounds(
                  _clipIndex,
                  _frameIndex,
                  pickedLayer,
                ) ??
                Rect.fromLTRB(
                  _stageOriginX + imageBounds.left / _stageRenderScale,
                  _stageOriginY + imageBounds.top / _stageRenderScale,
                  _stageOriginX + imageBounds.right / _stageRenderScale,
                  _stageOriginY + imageBounds.bottom / _stageRenderScale,
                );
            _stageResizeHandle = resizeHandle;
            _stageResizeInitialBoundsInImage = imageBounds;
            _stageResizePreviewBoundsInImage = imageBounds;
            _stageResizeAnchorInScene = _stageResizeAnchor(
              sceneBounds,
              resizeHandle,
            );
          }
        }
      }

      if (canStartTransform && fitScale > 0) {
        _stageDragPreparationFuture = _prepareStageDragPreview(
          pickedLayer,
          fitScale,
        );
      }
      _stageLongPressLayer = pickedLayer >= 0 && activeResizeHandle == null
          ? pickedLayer
          : null;
      _stageLongPressTriggered = false;
      if (pickedLayer >= 0 && activeResizeHandle == null) {
        _stageLongPressTimer?.cancel();
        _stageLongPressTimer = Timer(const Duration(milliseconds: 560), () {
          _stageLongPressTimer = null;
          if (!mounted ||
              _stagePointers.length != 1 ||
              _stageDragChanged ||
              _stageLongPressLayer != pickedLayer ||
              _selectedLayer != pickedLayer) {
            return;
          }
          _stageLongPressTriggered = true;
          unawaited(_showObjectActionSheet(pickedLayer));
        });
      }
    } else {
      _stageLongPressTimer?.cancel();
      _stageLongPressTimer = null;
      _stageLongPressLayer = null;
      _stageSelectionOnlyGesture = false;
      _stageDragRecordEnabled = false;
      _stageDragRecordStart = null;
      _stageDragRecordSamples.clear();
      if (_stageDragTargetLayer != null) {
        _stageDragChanged = false;
        _stageDragScale = null;
        _stageDragTargetLayer = null;
        _stageDragInitialTransform = null;
        _clearStageDragPreview();
      }
      _lastStagePointer = null;
      _stagePointerStartLocal = null;
    }
  }

  @override
  void _stagePointerMove(PointerMoveEvent event, double fitScale) {
    if (_stageLongPressTriggered || _stagePointers.length != 1 || fitScale <= 0)
      return;
    final pointerStart = _stagePointerStartLocal;
    if (pointerStart == null) return;

    final totalDelta = event.localPosition - pointerStart;
    if (_stageSelectionOnlyGesture) {
      if (totalDelta.distance < kTouchSlop) return;
      _stageSelectionOnlyGesture = false;
      _stagePointerStartLocal = null;
      _stageLongPressTimer?.cancel();
      _stageLongPressTimer = null;
      _stageLongPressLayer = null;
      showEditorSnackBar(tr('sc_selectObjectBeforeMoving'));
      return;
    }
    if (!_stageDragChanged && totalDelta.distance < kTouchSlop) {
      _lastStagePointer = event.localPosition;
      return;
    }

    final isFirstDragUpdate = !_stageDragChanged;
    if (isFirstDragUpdate) {
      _stageDragChanged = true;
      _stageLongPressTimer?.cancel();
      _stageLongPressTimer = null;
      _stageLongPressLayer = null;
    }

    final targetLayer = _stageDragTargetLayer;
    if (targetLayer != null) {
      final initial = _stageDragInitialTransform;
      if (initial == null) {
        _stageLog('move.no-initial', {'target': targetLayer});
        return;
      }
      if (isFirstDragUpdate &&
          _stageDragPreviewImage == null &&
          _stageDragUnderlayImage == null &&
          !_stageDragPreviewPending) {
        _stageDragPreparationFuture = _prepareStageDragPreview(
          targetLayer,
          fitScale,
        );
      }
      final zoom = _stageTransformController.value.getMaxScaleOnAxis();
      _stageDragScale ??= Offset(
        fitScale * zoom * _stageRenderScale,
        _stageLastFitScaleY * zoom * _stageRenderScale,
      );

      final resizeHandle = _stageResizeHandle;
      if (resizeHandle != null) {
        final initialBounds = _stageResizeInitialBoundsInImage;
        if (initialBounds == null || initialBounds.isEmpty) return;
        final deltaInImage = totalDelta / (fitScale * zoom);
        final growsRight =
            resizeHandle == _StageResizeHandle.topRight ||
            resizeHandle == _StageResizeHandle.bottomRight;
        final growsDown =
            resizeHandle == _StageResizeHandle.bottomLeft ||
            resizeHandle == _StageResizeHandle.bottomRight;
        final minWidth = math.max(0.1, initialBounds.width * 0.02).toDouble();
        final minHeight = math.max(0.1, initialBounds.height * 0.02).toDouble();
        final anchorX = growsRight ? initialBounds.left : initialBounds.right;
        final anchorY = growsDown ? initialBounds.top : initialBounds.bottom;
        var maxWidth = initialBounds.width * 100.0;
        var maxHeight = initialBounds.height * 100.0;
        final stageBounds = _stageSceneBounds();
        if (stageBounds != null &&
            _stageRenderScale.isFinite &&
            _stageRenderScale > 0) {
          final stageInImage = Rect.fromLTRB(
            (stageBounds.left - _stageOriginX) * _stageRenderScale,
            (stageBounds.top - _stageOriginY) * _stageRenderScale,
            (stageBounds.right - _stageOriginX) * _stageRenderScale,
            (stageBounds.bottom - _stageOriginY) * _stageRenderScale,
          );
          final availableWidth = growsRight
              ? stageInImage.right - anchorX
              : anchorX - stageInImage.left;
          final availableHeight = growsDown
              ? stageInImage.bottom - anchorY
              : anchorY - stageInImage.top;
          maxWidth = math
              .min(maxWidth, math.max(minWidth, availableWidth))
              .toDouble();
          maxHeight = math
              .min(maxHeight, math.max(minHeight, availableHeight))
              .toDouble();
        }
        final newWidth = math
            .min(
              maxWidth,
              math.max(
                minWidth,
                initialBounds.width +
                    (growsRight ? deltaInImage.dx : -deltaInImage.dx),
              ),
            )
            .toDouble();
        final newHeight = math
            .min(
              maxHeight,
              math.max(
                minHeight,
                initialBounds.height +
                    (growsDown ? deltaInImage.dy : -deltaInImage.dy),
              ),
            )
            .toDouble();
        final nextBounds = Rect.fromLTRB(
          growsRight ? anchorX : anchorX - newWidth,
          growsDown ? anchorY : anchorY - newHeight,
          growsRight ? anchorX + newWidth : anchorX,
          growsDown ? anchorY + newHeight : anchorY,
        );
        _stageResizePreviewBoundsInImage = nextBounds;
        _stageResizePreviewRectNotifier.value = Rect.fromLTRB(
          nextBounds.left * fitScale,
          nextBounds.top * fitScale,
          nextBounds.right * fitScale,
          nextBounds.bottom * fitScale,
        );

        _stageDragDeltaNotifier.value = Offset.zero;
        if (isFirstDragUpdate) {
          _stageLog('resize.start', {
            'target': targetLayer,
            'handle': resizeHandle.name,
            'bounds': initialBounds,
          });
        }
      } else {
        final constrainedDelta = _clampStageDragDelta(
          targetLayer,
          totalDelta,
          _stageDragScale!,
        );
        _stageDragDeltaNotifier.value = constrainedDelta;
        if (isFirstDragUpdate) {
          _stageLog('move.start', {
            'target': targetLayer,
            'totalDelta': totalDelta,
            'zoom': zoom,
            'fitScale': fitScale,
            'stageRenderScale': _stageRenderScale,
            'sceneScale': '(${_stageDragScale!.dx},${_stageDragScale!.dy})',
          });
        }
        if (_stageDragRecordEnabled)
          _captureStageDragSample(event, constrainedDelta);
      }
    } else {
      final delta = isFirstDragUpdate
          ? totalDelta
          : event.localPosition - (_lastStagePointer ?? event.localPosition);
      if (delta.distanceSquared > 0) {
        final translated = Matrix4.translationValues(delta.dx, delta.dy, 0)
          ..multiply(_stageTransformController.value);
        _stageTransformController.value = translated;
      }
    }
    _lastStagePointer = event.localPosition;
  }
}
