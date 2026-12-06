part of '../sc_editor_screen.dart';

mixin _ScEditorStageRenderingMixin on _ScEditorScreenStateBase {
  void _scheduleStageQualityUpgrade() {
    final zoom = _stageTransformController.value.getMaxScaleOnAxis();
    final desiredDimension = zoom >= 2.0 ? 4096 : (zoom >= 1.35 ? 3072 : 2048);
    if (!zoom.isFinite || desiredDimension <= _stageQualityDimension) return;

    _stageQualityRenderTimer?.cancel();
    _stageQualityRenderTimer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted || _document == null || _saving || _clipLoading || _playing)
        return;
      final currentZoom = _stageTransformController.value.getMaxScaleOnAxis();
      final latestDimension = currentZoom >= 2.0
          ? 4096
          : (currentZoom >= 1.35 ? 3072 : 2048);
      if (latestDimension <= _stageQualityDimension) return;
      _stageQualityDimension = latestDimension;
      _stageLog('quality.upgrade', {
        'zoom': currentZoom,
        'maxDimension': latestDimension,
      });
      unawaited(
        _renderStage(
          maxDimension: latestDimension,
          invalidateFrameCache: false,
        ),
      );
    });
  }

  @override
  Future<void> _renderStage({
    bool stopPlaybackOnError = false,
    int maxDimension = 2048,
    bool invalidateFrameCache = true,
  }) async {
    final requestedQualityDimension = _playing
        ? maxDimension
        : (maxDimension > _stageQualityDimension
              ? maxDimension
              : _stageQualityDimension);
    _stageLog('render.req', {
      'clip': _clipIndex,
      'frame': _frameIndex,
      'maxDim': requestedQualityDimension,
      'invalidate': invalidateFrameCache,
      'active': _renderJobActive,
      'dragTarget': _stageDragTargetLayer,
      'selected': _selectedLayer,
    });

    if (invalidateFrameCache) {
      _backgroundClipCacheDisabledForSession = true;
      _clearStageFrameCache();
      _document?.clearRenderSceneCache();
    }
    if (_renderJobActive) {
      _renderQueued = true;
      _queuedRenderMaxDimension = requestedQualityDimension;
      _queuedRenderStopPlaybackOnError = stopPlaybackOnError;
      _queuedRenderInvalidateFrameCache =
          _queuedRenderInvalidateFrameCache || invalidateFrameCache;
      _stageLog('render.queued', {
        'maxDim': _queuedRenderMaxDimension,
        'invalidate': _queuedRenderInvalidateFrameCache,
      });
      return;
    }
    _renderJobActive = true;
    var requestedMaxDimension = requestedQualityDimension;
    var requestedStopPlaybackOnError = stopPlaybackOnError;
    var requestedInvalidateFrameCache = invalidateFrameCache;
    try {
      do {
        if (_queuedRenderMaxDimension != null) {
          requestedMaxDimension = _queuedRenderMaxDimension!;
          requestedStopPlaybackOnError = _queuedRenderStopPlaybackOnError;
          requestedInvalidateFrameCache =
              requestedInvalidateFrameCache ||
              _queuedRenderInvalidateFrameCache;
          _queuedRenderMaxDimension = null;
          _queuedRenderStopPlaybackOnError = false;
          _queuedRenderInvalidateFrameCache = false;
        }
        _renderQueued = false;
        final document = _document;
        if (document == null || document.movieClips.isEmpty || !mounted) break;
        final ticket = ++_renderTicket;
        final cacheEpoch = _stageFrameCacheEpoch;
        final clipIndex = _clipIndex;
        final frameIndex = _frameIndex;

        _stageRenderImageRevisionAtStart = _stageImageRevision;
        final cacheKey = _stageFrameCacheKey(
          clipIndex,
          frameIndex,
          requestedMaxDimension,
        );
        _stageLog('render.run', {
          'ticket': ticket,
          'clip': clipIndex,
          'frame': frameIndex,
          'maxDim': requestedMaxDimension,
          'invalidate': requestedInvalidateFrameCache,
        });
        _stageLongPressTimer?.cancel();
        _stageLongPressTimer = null;
        _rendering = true;
        _stageError = null;
        _renderBusyNotifier.value = true;
        _stageRevisionNotifier.value++;
        try {
          final cached = _takeStageFrameCache(cacheKey);
          if (cached != null && cacheEpoch == _stageFrameCacheEpoch) {
            _stageLog('render.cache-hit', {
              'ticket': ticket,
              'clip': clipIndex,
              'frame': frameIndex,
            });
            final nextImage = cached.image?.clone();
            final previous = _stageImage;
            _stageImage = nextImage;
            _stageImageClipIndex = nextImage == null ? -1 : clipIndex;
            _stageImageFrameIndex = nextImage == null ? -1 : frameIndex;
            _stageImageQualityDimension = nextImage == null
                ? 0
                : requestedMaxDimension;
            _stageRenderScale = cached.pixelsPerSceneUnit;
            _stageOriginX = cached.originX;
            _stageOriginY = cached.originY;
            _stageDiagnostics = cached.diagnostics;
            _stageTextFields = cached.textFields;
            _stageMaskPaths = cached.maskPaths;
            _stageImageRevision++;

            _stageVisualOffsetNotifier.value = Offset.zero;
            _stageViewportAspectChangePending = false;
            if (_stageDragTargetLayer == null) {
              _clearStageDragPreview();
              _stageCommittedDragDelta = null;
            }
            _stageRevisionNotifier.value++;
            _disposeScStageImageAfterFrame(previous);
            continue;
          }

          final preRendered = _preRenderedStageFrames[cacheKey];
          if (preRendered != null && cacheEpoch == _stageFrameCacheEpoch) {
            ui.Image? decodedImage;
            try {
              if (preRendered.hasImage) {
                final imageFile = preRendered.imageFile;
                if (imageFile == null || !await imageFile.exists()) {
                  throw StateError('Pre-rendered frame cache file is missing');
                }
                final pngBytes = await imageFile.readAsBytes();
                final codec = await ui.instantiateImageCodec(pngBytes);
                try {
                  final decoded = await codec.getNextFrame();
                  decodedImage = decoded.image;
                } finally {
                  codec.dispose();
                }
              }
              if (!mounted ||
                  ticket != _renderTicket ||
                  clipIndex != _clipIndex ||
                  frameIndex != _frameIndex) {
                decodedImage?.dispose();
                _renderQueued = _queuedRenderMaxDimension != null;
                continue;
              }
              final cachedResult = ScRenderedFrame(
                image: decodedImage,
                pixelsPerSceneUnit: preRendered.pixelsPerSceneUnit,
                originX: preRendered.originX,
                originY: preRendered.originY,
                diagnostics: preRendered.diagnostics,
                textFields: preRendered.textFields,
                maskPaths: preRendered.maskPaths,
              );
              final cacheStored = _storeStageFrameCache(cacheKey, cachedResult);
              final nextImage = cachedResult.image?.clone();
              if (!cacheStored) cachedResult.image?.dispose();
              final previous = _stageImage;
              _stageImage = nextImage;
              _stageImageClipIndex = nextImage == null ? -1 : clipIndex;
              _stageImageFrameIndex = nextImage == null ? -1 : frameIndex;
              _stageImageQualityDimension = nextImage == null
                  ? 0
                  : requestedMaxDimension;
              _stageRenderScale = cachedResult.pixelsPerSceneUnit;
              _stageOriginX = cachedResult.originX;
              _stageOriginY = cachedResult.originY;
              _stageDiagnostics = cachedResult.diagnostics;
              _stageTextFields = cachedResult.textFields;
              _stageMaskPaths = cachedResult.maskPaths;
              _stageImageRevision++;

              _stageVisualOffsetNotifier.value = Offset.zero;
              _stageViewportAspectChangePending = false;
              if (_stageDragTargetLayer == null) {
                _clearStageDragPreview();
              }
              _stageRevisionNotifier.value++;
              _disposeScStageImageAfterFrame(previous);
              continue;
            } catch (_) {
              decodedImage?.dispose();

              _preRenderedStageFrames.remove(cacheKey);
            }
          }

          final result = await document.renderFrame(
            clipIndex,
            frameIndex,
            maxDimension: requestedMaxDimension,
          );
          if (!mounted) {
            result.image?.dispose();
            break;
          }
          if (ticket != _renderTicket ||
              clipIndex != _clipIndex ||
              frameIndex != _frameIndex) {
            _stageLog('render.stale', {
              'ticket': ticket,
              'currentTicket': _renderTicket,
              'clip': clipIndex,
              'curClip': _clipIndex,
              'frame': frameIndex,
              'curFrame': _frameIndex,
            });
            result.image?.dispose();
            _renderQueued = _queuedRenderMaxDimension != null;
            continue;
          }
          final cacheStored =
              cacheEpoch == _stageFrameCacheEpoch &&
              _storeStageFrameCache(cacheKey, result);
          final nextImage = result.image?.clone();
          if (!cacheStored) result.image?.dispose();
          final prevOriginX = _stageOriginX;
          final prevOriginY = _stageOriginY;
          final previous = _stageImage;

          final hadPreviousImageInSameClip =
              nextImage != null &&
              previous != null &&
              _stageImageClipIndex == clipIndex;
          _stageImage = nextImage;
          _stageImageClipIndex = nextImage == null ? -1 : clipIndex;
          _stageImageFrameIndex = nextImage == null ? -1 : frameIndex;
          _stageImageQualityDimension = nextImage == null
              ? 0
              : requestedMaxDimension;
          _stageRenderScale = result.pixelsPerSceneUnit;
          _stageOriginX = result.originX;
          _stageOriginY = result.originY;
          _stageDiagnostics = result.diagnostics;
          _stageTextFields = result.textFields;
          _stageMaskPaths = result.maskPaths;
          _stageImageRevision++;
          if (_stageDragTargetLayer == null) {
            final committed = _stageCommittedDragDelta;
            final originShifted =
                (prevOriginX - result.originX).abs() > 0.001 ||
                (prevOriginY - result.originY).abs() > 0.001;
            final viewportAspectChanged = _stageViewportAspectChangePending;
            if (hadPreviousImageInSameClip &&
                originShifted &&
                !viewportAspectChanged) {
              final fit = _stageLastFitScale;
              final compensation = Offset(
                (result.originX - prevOriginX) *
                    result.pixelsPerSceneUnit *
                    fit,
                (result.originY - prevOriginY) *
                    result.pixelsPerSceneUnit *
                    _stageLastFitScaleY,
              );

              _stageVisualOffsetNotifier.value = compensation;
              _stageLog('render.origin-compensate', {
                'committed': committed,
                'comp': compensation,
                'prevOrigin': '($prevOriginX,$prevOriginY)',
                'newOrigin': '(${result.originX},${result.originY})',
              });
            } else {
              _stageVisualOffsetNotifier.value = Offset.zero;
              if (committed != null) {
                _stageLog('render.commit-applied', {'committed': committed});
              }
            }
            if (viewportAspectChanged)
              _stageViewportAspectChangePending = false;
            _clearStageDragPreview();
            _stageCommittedDragDelta = null;
          }
          _stageLog('render.done', {
            'ticket': ticket,
            'clip': clipIndex,
            'frame': frameIndex,
            'hasImage': nextImage != null,
            'originX': result.originX,
            'originY': result.originY,
            'imgW': nextImage?.width,
            'imgH': nextImage?.height,
            'scale': result.pixelsPerSceneUnit,
            'dragTarget': _stageDragTargetLayer,
            'selected': _selectedLayer,
          });
          _stageRevisionNotifier.value++;
          _disposeScStageImageAfterFrame(previous);
        } catch (e) {
          if (!mounted) break;
          if (clipIndex != _clipIndex || frameIndex != _frameIndex) {
            _renderQueued = _queuedRenderMaxDimension != null;
            continue;
          }
          final previous = _stageImage;
          final canKeepLowerResolutionImage =
              !requestedInvalidateFrameCache &&
              previous != null &&
              _stageImageClipIndex == clipIndex &&
              _stageImageFrameIndex == frameIndex &&
              requestedMaxDimension > _stageImageQualityDimension;
          if (canKeepLowerResolutionImage) {
            _stageQualityDimension = _stageImageQualityDimension;
            _stageError = null;
            _stageLog('quality.fallback', {
              'requested': requestedMaxDimension,
              'kept': _stageImageQualityDimension,
              'error': e.toString(),
            });
          } else {
            _stageImage = null;
            _stageImageClipIndex = -1;
            _stageImageFrameIndex = -1;
            _stageImageQualityDimension = 0;
            _stageImageRevision++;
            _stageVisualOffsetNotifier.value = Offset.zero;
            _stageError = _localizedError(e);
            _stageDiagnostics = const ScRenderDiagnostics();
            _stageTextFields = const <ScRenderedTextField>[];
            _stageMaskPaths = const <int, ui.Path>{};
            if (_stageDragTargetLayer == null) {
              _clearStageDragPreview();
            }
            _disposeScStageImageAfterFrame(previous);
          }
          _stageRevisionNotifier.value++;
          if (requestedStopPlaybackOnError && _playing) {
            _stopPlayback();
            showEditorSnackBar(tr('sc_previewPausedFrameError'), isError: true);
          }
        }
      } while (_renderQueued && mounted);
    } finally {
      _renderJobActive = false;
      if (mounted && _queuedRenderMaxDimension != null && !_saving) {
        final queuedDimension = _queuedRenderMaxDimension!;
        final queuedStopOnError = _queuedRenderStopPlaybackOnError;
        final queuedInvalidate = _queuedRenderInvalidateFrameCache;
        _queuedRenderMaxDimension = null;
        _queuedRenderStopPlaybackOnError = false;
        _queuedRenderInvalidateFrameCache = false;
        _renderQueued = false;
        scheduleMicrotask(
          () => _renderStage(
            maxDimension: queuedDimension,
            stopPlaybackOnError: queuedStopOnError,
            invalidateFrameCache: queuedInvalidate,
          ),
        );
      }
      if (mounted && _rendering) {
        _rendering = false;
        _renderBusyNotifier.value = false;
        _stageRevisionNotifier.value++;

        if (_activeDockPanel == 'timeline' &&
            _dockFrameLabelController != null) {
          final document = _document;
          if (document != null && !document.isClosed) {
            _dockFrameLabelController!.text = document.frameLabel(
              _clipIndex,
              _frameIndex,
            );
          }
        }
        if (_pendingPreviewPlayback &&
            !_playing &&
            !_saving &&
            !_clipLoading &&
            _frameCount > 1) {
          _pendingPreviewPlayback = false;
          scheduleMicrotask(_togglePlayback);
        }
      }
    }
  }
}
