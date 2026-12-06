part of '../sc_editor_screen.dart';

mixin _ScEditorPlaybackMixin on _ScEditorScreenStateBase {
  @override
  void _togglePlayback() {
    if (_playing || _pendingPreviewPlayback) {
      if (_pendingPreviewPlayback && mounted) {
        setState(() => _pendingPreviewPlayback = false);
      }
      if (_playing) _stopPlayback();
      return;
    }
    if (_saving || _rendering || _clipLoading || _frameCount <= 1) return;
    if (_recordTransforms) {
      setState(() => _recordTransforms = false);
    }
    if (!_playbackFramesPrepared) {
      _playbackFramesPrepared = true;
      setState(() => _pendingPreviewPlayback = true);
      unawaited(_renderStage(maxDimension: 2048, invalidateFrameCache: false));
      return;
    }
    if (_justRecordedAnimation && _frameCount > 1) {
      _justRecordedAnimation = false;
      unawaited(_selectFrame(0, fromPlayback: true, maxDimension: 2048));
    }
    _playbackFrameIndexNotifier.value = _frameIndex;
    setState(() => _playing = true);
    _playTimer = Timer.periodic(
      Duration(milliseconds: (1000 / _fps).round().clamp(8, 1000).toInt()),
      (_) {
        if (_rendering ||
            _stageInteractionActive ||
            _stagePointers.isNotEmpty ||
            _stageDragFinishPending)
          return;
        _selectFrame(
          (_frameIndex + 1) % _frameCount,
          fromPlayback: true,
          maxDimension: 2048,
        );
      },
    );
  }

  @override
  void _stopPlayback() {
    _playTimer?.cancel();
    _playTimer = null;
    final wasPlaying = _playing;
    _pendingPreviewPlayback = false;
    _stageInteractionActive = false;
    if (wasPlaying) {
      _renderTicket++;
      _renderQueued = false;
      _queuedRenderMaxDimension = null;
      _queuedRenderStopPlaybackOnError = false;
      _queuedRenderInvalidateFrameCache = false;
    }

    if (mounted && wasPlaying) setState(() => _playing = false);
    if (wasPlaying &&
        _document != null &&
        _stageQualityDimension > _stageImageQualityDimension) {
      unawaited(
        _renderStage(
          maxDimension: _stageQualityDimension,
          invalidateFrameCache: false,
        ),
      );
    }
  }
}
