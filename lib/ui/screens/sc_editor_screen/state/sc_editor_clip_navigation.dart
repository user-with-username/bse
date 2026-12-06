part of '../sc_editor_screen.dart';

mixin _ScEditorClipNavigationMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _previewMovieClip(int index) async {
    final document = _document;
    if (_saving ||
        index < 0 ||
        document == null ||
        index >= document.movieClips.length) {
      return;
    }
    if ((_playing || _pendingPreviewPlayback) && index == _clipIndex) {
      if (_playing) {
        _stopPlayback();
      } else if (mounted) {
        setState(() => _pendingPreviewPlayback = false);
      }
      return;
    }
    final frameCount = document.movieClips[index].frameCount
        .clamp(1, 65535)
        .toInt();

    const previewDimension = 2048;
    _pendingPreviewPlayback = false;
    if (index != _clipIndex) {
      await _activateClip(index, render: true);
    } else {
      setState(() {
        _selectedLayer = null;
        _transform = null;
        _alpha = 100.0;
        _justRecordedAnimation = false;
        _playbackFramesPrepared = false;
      });
      if (frameCount > 1) {
        final prepared = await _preRenderClipFrames(
          index,
          maxDimension: previewDimension,
        );
        if (!mounted || _document != document || _clipIndex != index) return;
        setState(() => _playbackFramesPrepared = prepared);
      }
      if (_frameIndex != 0) setState(() => _frameIndex = 0);
      await _renderStage(
        maxDimension: frameCount > 1 ? previewDimension : 2048,
        invalidateFrameCache: false,
      );
      while (mounted &&
          _document == document &&
          _clipIndex == index &&
          (_renderJobActive || _queuedRenderMaxDimension != null)) {
        await Future<void>.delayed(const Duration(milliseconds: 8));
      }
      if (mounted &&
          _document == document &&
          _clipIndex == index &&
          _clipLoading) {
        setState(() => _clipLoading = false);
      }
    }
    if (!mounted || _document != document || _clipIndex != index) return;
    if (frameCount > 1 && !_playing) {
      if (_rendering || _clipLoading) {
        if (mounted) setState(() => _pendingPreviewPlayback = true);
      } else {
        _togglePlayback();
      }
    }
  }

  Future<bool> _preRenderClipFrames(
    int clipIndex, {
    required int maxDimension,
  }) async {
    final document = _document;
    if (document == null || clipIndex != _clipIndex || _frameCount <= 1)
      return true;

    final ticket = ++_clipPreloadTicket;
    final cacheEpoch = _stageFrameCacheEpoch;
    final totalFrames = _frameCount;
    const maxPreRenderedBytes = 1024 * 1024 * 1024;

    setState(() {
      _clipPreloading = true;
      _clipPreloadFrame = 0;
      _clipPreloadFrameCount = totalFrames;
      _clipLoading = true;
    });

    try {
      String? fingerprint;
      if (!_backgroundClipCacheDisabledForSession) {
        try {
          fingerprint = await ScClipBackgroundPreparer.scheduleDocument(
            document.sourcePath,
            <int>[clipIndex],
            maxDimension: maxDimension,
          );
        } catch (_) {
          fingerprint = null;
        }
      }

      if (fingerprint != null && fingerprint.isNotEmpty) {
        final persistentFrames =
            await ScClipBackgroundPreparer.readCompletedClip(
              fingerprint: fingerprint,
              clipIndex: clipIndex,
              maxDimension: maxDimension,
              expectedFrames: totalFrames,
            );
        if (persistentFrames != null && persistentFrames.isNotEmpty) {
          for (final prepared in persistentFrames) {
            if (!mounted ||
                ticket != _clipPreloadTicket ||
                cacheEpoch != _stageFrameCacheEpoch ||
                _document != document ||
                _clipIndex != clipIndex) {
              return false;
            }
            final diagnostics = prepared.diagnostics;
            final metadata = await document.readFrameMetadata(
              clipIndex,
              prepared.frameIndex,
              pixelsPerSceneUnit: prepared.pixelsPerSceneUnit,
              originX: prepared.originX,
              originY: prepared.originY,
              diagnostics: ScRenderDiagnostics(
                textFields: 0,
                unknownObjects: diagnostics[1],
                missingTextures: diagnostics[2],
                emptyShapes: diagnostics[3],
                invalidGeometry: diagnostics[4],
                unsupportedBlendModes: diagnostics[5],
                renderErrors: diagnostics[6],
                fullyTransparent: diagnostics[7],
              ),
            );
            final key = _stageFrameCacheKey(
              clipIndex,
              prepared.frameIndex,
              maxDimension,
            );
            _preRenderedStageFrames[key] = _CachedStageFrame(
              image: null,
              imageFile: prepared.imageFile,
              hasImage: prepared.hasImage,
              pixelsPerSceneUnit: prepared.pixelsPerSceneUnit,
              originX: prepared.originX,
              originY: prepared.originY,
              diagnostics: metadata.diagnostics,
              textFields: metadata.textFields,
              maskPaths: metadata.maskPaths,
              byteSize: 0,
            );
            if (prepared.imageFile != null) {
              _preRenderedDiskBytes += await prepared.imageFile!.length();
            }
            if (prepared.frameIndex == 0 ||
                prepared.frameIndex % 3 == 0 ||
                prepared.frameIndex == totalFrames - 1) {
              if (mounted && ticket == _clipPreloadTicket) {
                setState(() => _clipPreloadFrame = prepared.frameIndex + 1);
              }
            }
          }
          if (persistentFrames.length == totalFrames) return true;
        }
      }

      var directory = _stageFrameCacheDirectory;
      if (directory == null || !await directory.exists()) {
        _preRenderedStageFrames.clear();
        _preRenderedDiskBytes = 0;
        directory = await Directory.systemTemp.createTemp(
          'bse_sc_clip_frames_',
        );
        _stageFrameCacheDirectory = directory;
      }
      final cacheDirectory = directory;

      for (var frameIndex = 0; frameIndex < totalFrames; frameIndex++) {
        if (!mounted ||
            ticket != _clipPreloadTicket ||
            cacheEpoch != _stageFrameCacheEpoch ||
            _document != document ||
            _clipIndex != clipIndex) {
          return false;
        }

        final key = _stageFrameCacheKey(clipIndex, frameIndex, maxDimension);
        final existingPreRendered = _preRenderedStageFrames[key];
        final existingFileUsable =
            existingPreRendered == null ||
            !existingPreRendered.hasImage ||
            (existingPreRendered.imageFile != null &&
                await existingPreRendered.imageFile!.exists());
        if (!mounted ||
            ticket != _clipPreloadTicket ||
            cacheEpoch != _stageFrameCacheEpoch ||
            _document != document ||
            _clipIndex != clipIndex) {
          return false;
        }
        if (_stageFrameCache.containsKey(key) ||
            (existingPreRendered != null && existingFileUsable)) {
          if (frameIndex == 0 ||
              frameIndex % 3 == 0 ||
              frameIndex == totalFrames - 1) {
            if (mounted && ticket == _clipPreloadTicket) {
              setState(() => _clipPreloadFrame = frameIndex + 1);
            }
          }
          continue;
        }
        if (existingPreRendered != null) _preRenderedStageFrames.remove(key);

        final rendered = await document.renderFrame(
          clipIndex,
          frameIndex,
          maxDimension: maxDimension,
        );
        final image = rendered.image;
        File? imageFile;
        try {
          if (!mounted ||
              ticket != _clipPreloadTicket ||
              cacheEpoch != _stageFrameCacheEpoch ||
              _document != document ||
              _clipIndex != clipIndex) {
            return false;
          }
          if (image != null) {
            final encoded = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (encoded == null)
              throw StateError(
                'Could not encode a pre-rendered MovieClip frame',
              );
            final bytes = encoded.buffer.asUint8List(
              encoded.offsetInBytes,
              encoded.lengthInBytes,
            );
            if (!mounted ||
                ticket != _clipPreloadTicket ||
                cacheEpoch != _stageFrameCacheEpoch ||
                _document != document ||
                _clipIndex != clipIndex) {
              return false;
            }
            if (_preRenderedDiskBytes + bytes.length > maxPreRenderedBytes) {
              throw StateError('MovieClip frame cache exceeds 1 GiB');
            }
            imageFile = File(
              '${cacheDirectory.path}/clip_${clipIndex}_frame_${frameIndex}_dim_$maxDimension.png',
            );
            await imageFile.writeAsBytes(bytes, flush: false);
            if (!mounted ||
                ticket != _clipPreloadTicket ||
                cacheEpoch != _stageFrameCacheEpoch ||
                _document != document ||
                _clipIndex != clipIndex) {
              return false;
            }
            _preRenderedDiskBytes += bytes.length;
          }
          _preRenderedStageFrames[key] = _CachedStageFrame(
            image: null,
            imageFile: imageFile,
            hasImage: image != null,
            pixelsPerSceneUnit: rendered.pixelsPerSceneUnit,
            originX: rendered.originX,
            originY: rendered.originY,
            diagnostics: rendered.diagnostics,
            textFields: rendered.textFields,
            maskPaths: rendered.maskPaths,
            byteSize: 0,
          );
        } finally {
          image?.dispose();
        }

        if (frameIndex == 0 ||
            frameIndex % 2 == 0 ||
            frameIndex == totalFrames - 1) {
          if (mounted && ticket == _clipPreloadTicket) {
            setState(() => _clipPreloadFrame = frameIndex + 1);
          }

          await Future<void>.delayed(Duration.zero);
        }
      }
      return true;
    } catch (error) {
      if (!mounted ||
          ticket != _clipPreloadTicket ||
          cacheEpoch != _stageFrameCacheEpoch) {
        return false;
      }

      _preRenderedStageFrames.clear();
      _preRenderedDiskBytes = 0;
      final directory = _stageFrameCacheDirectory;
      _stageFrameCacheDirectory = null;
      if (directory != null) {
        unawaited(
          directory.delete(recursive: true).catchError((_) => directory),
        );
      }
      if (mounted) {
        showEditorSnackBar(
          'Предварительный рендер не завершился: ${_localizedError(error)}',
          isError: true,
        );
      }
      return false;
    } finally {
      if (mounted && ticket == _clipPreloadTicket) {
        setState(() {
          _clipPreloading = false;
          _clipPreloadFrame = 0;
          _clipPreloadFrameCount = 0;
        });
      }
    }
  }

  @override
  Future<void> _activateClip(int index, {bool render = true}) async {
    final document = _document;
    if (document == null ||
        _saving ||
        index < 0 ||
        index >= document.movieClips.length) {
      return;
    }
    final activationTicket = ++_clipActivationTicket;
    _pendingPreviewPlayback = false;
    _stopPlayback();
    _playbackFramesPrepared = false;
    _layersRefreshTicket++;
    _layersLoadFuture = null;
    _pendingLayerPick = null;
    _setActiveDockPanel(null);
    _animationStudioOpen = false;
    _stageTransformController.value = Matrix4.identity();

    _stageVisualOffsetNotifier.value = Offset.zero;
    _stageImageClipIndex = -1;
    _stageImageFrameIndex = -1;
    _stageImageQualityDimension = 0;
    _stageImageRevision++;
    _stageLastSelectionBoundsInImage = null;
    _stageLastSelectionImageRevision = -1;

    _stageQualityRenderTimer?.cancel();
    _stageQualityDimension = 2048;
    _stageCommittedDragDelta = null;
    final clipSummary = document.movieClips[index];
    final frameCount = clipSummary.frameCount.clamp(1, 65535).toInt();
    final frameRate = clipSummary.frameRate.clamp(1, 120).toInt();
    setState(() {
      _clipLoading = true;
      _renderTicket++;
      _clipIndex = index;
      _frameIndex = 0;
      _frameCount = frameCount;
      _fps = frameRate <= 0 ? 24 : frameRate;
      _recordTransforms = false;
      _selectedTimelineFrames.clear();
      _frameSelectionMode = false;
      _frameSelectionAnchor = null;
      _frameClipboard = <_ScFrameSnapshot>[];
      _justRecordedAnimation = false;
      _animationStartFrame = null;
      _animationEndFrame = null;
      _layers = const <ScLayerInfo>[];
      _layersLoadedClipIndex = -1;
      _layersLoading = false;
      _selectedLayer = null;
      _transform = null;
      _alpha = 100.0;
      _stageError = null;
      _stageDiagnostics = const ScRenderDiagnostics();
      _stageOriginX = 0;
      _stageOriginY = 0;
    });

    try {
      if (!mounted ||
          activationTicket != _clipActivationTicket ||
          _document != document)
        return;
      var framesPrepared = false;
      if (render && frameCount > 1) {
        framesPrepared = await _preRenderClipFrames(index, maxDimension: 2048);
        if (!mounted ||
            activationTicket != _clipActivationTicket ||
            _document != document)
          return;
      }
      setState(() {
        _playbackFramesPrepared = framesPrepared;
        _selectedLayer = null;
        _transform = null;
        _alpha = 100.0;
        if (!render) _clipLoading = false;
      });
      if (render) {
        await _renderStage(maxDimension: 2048, invalidateFrameCache: false);
        while (mounted &&
            activationTicket == _clipActivationTicket &&
            _document == document &&
            (_renderJobActive || _queuedRenderMaxDimension != null)) {
          await Future<void>.delayed(const Duration(milliseconds: 8));
        }
        if (mounted &&
            activationTicket == _clipActivationTicket &&
            _document == document) {
          setState(() => _clipLoading = false);
        }
      }
    } catch (e) {
      if (!mounted || activationTicket != _clipActivationTicket) return;
      setState(() {
        _clipLoading = false;
        _clipPreloading = false;
        _clipPreloadFrame = 0;
        _clipPreloadFrameCount = 0;
        _stageError = _localizedError(e);
      });
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _selectFrame(
    int index, {
    bool fromPlayback = false,
    int maxDimension = 2048,
  }) async {
    if (_clipLoading || _saving || index < 0 || index >= _frameCount) return;
    if (!fromPlayback) _justRecordedAnimation = false;
    final document = _document;
    if (document == null) return;
    if (fromPlayback) {
      _frameIndex = index;
      _playbackFrameIndexNotifier.value = index;
      _transform = _selectedLayer == null
          ? null
          : document.layerTransform(_clipIndex, index, _selectedLayer!);
      _alpha = _selectedLayer == null
          ? 100.0
          : (document.layerAlpha(_clipIndex, index, _selectedLayer!) ?? 100.0);
    } else {
      setState(() {
        _frameIndex = index;
        _transform = _selectedLayer == null
            ? null
            : document.layerTransform(_clipIndex, index, _selectedLayer!);
        _alpha = _selectedLayer == null
            ? 100.0
            : (document.layerAlpha(_clipIndex, index, _selectedLayer!) ??
                  100.0);
      });
      _playbackFrameIndexNotifier.value = index;
    }
    await _renderStage(
      stopPlaybackOnError: fromPlayback,
      maxDimension: maxDimension,
      invalidateFrameCache: false,
    );
  }
}
