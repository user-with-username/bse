part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineLayerLoadingMixin on _ScEditorScreenStateBase {
  @override
  void _syncTimelineScroll(ScrollController source) {
    if (_syncingTimelineScroll || !source.hasClients) return;
    _syncingTimelineScroll = true;
    try {
      final offset = source.offset;
      _timelineScrollOffset = offset;
      final controllers = <ScrollController>[
        ?_timelineRulerScrollController,
        ..._timelineLayerScrollControllers.values,
      ];
      for (final controller in controllers) {
        if (identical(controller, source) || !controller.hasClients) continue;
        final target = offset
            .clamp(0.0, controller.position.maxScrollExtent)
            .toDouble();
        if ((controller.offset - target).abs() > 0.5) controller.jumpTo(target);
      }
    } finally {
      _syncingTimelineScroll = false;
    }
  }

  @override
  Future<void> _ensureLayersLoaded({Offset? pendingPick}) async {
    final document = _document;
    if (document == null) return;
    final clip = _clipIndex;
    if (pendingPick != null) _pendingLayerPick = pendingPick;
    if (_layersLoadedClipIndex == clip) {
      final point = _pendingLayerPick;
      _pendingLayerPick = null;
      if (point != null) _pickLayerAt(point);
      return;
    }

    final activeLoad = _layersLoadFuture;
    if (activeLoad != null) {
      await activeLoad;
      return;
    }

    final ticket = ++_layersRefreshTicket;
    Future<void> load() async {
      if (mounted) setState(() => _layersLoading = true);
      try {
        final layers = await document.layersForAsync(
          clip,
          chunkSize: 512,
          shouldCancel: () =>
              !mounted ||
              _document != document ||
              _clipIndex != clip ||
              ticket != _layersRefreshTicket,
        );
        if (!mounted ||
            _document != document ||
            clip != _clipIndex ||
            ticket != _layersRefreshTicket)
          return;
        _ensureTimelineScrollControllers(layers.length);
        setState(() {
          _layers = layers;
          _layersLoadedClipIndex = clip;
          _selectedLayer = null;
          _transform = null;
          _alpha = 100.0;
          _selectedLayerIndices.clear();
          _layerMultiSelectMode = false;
          _layersLoading = false;
        });
      } catch (e) {
        if (mounted && _document == document && clip == _clipIndex) {
          setState(() => _layersLoading = false);
          showEditorSnackBar(_localizedError(e), isError: true);
        }
      }
    }

    final task = load();
    _layersLoadFuture = task;
    try {
      await task;
    } finally {
      if (identical(_layersLoadFuture, task)) _layersLoadFuture = null;
    }
    final point = _pendingLayerPick;
    _pendingLayerPick = null;
    if (point != null && mounted && _layersLoadedClipIndex == clip) {
      _pickLayerAt(point);
    }
  }

  @override
  Future<void> _refreshLayers({bool keepSelection = true}) async {
    final document = _document;
    if (document == null) return;
    final clip = _clipIndex;
    final frame = _frameIndex;
    final ticket = ++_layersRefreshTicket;
    final previousSelection = _selectedLayer;
    final layers = await document.layersForAsync(clip);
    if (!mounted ||
        _document != document ||
        clip != _clipIndex ||
        ticket != _layersRefreshTicket)
      return;
    _ensureTimelineScrollControllers(layers.length);
    final selected =
        keepSelection && previousSelection != null && layers.isNotEmpty
        ? previousSelection.clamp(0, layers.length - 1).toInt()
        : null;
    setState(() {
      _layers = layers;
      _layersLoadedClipIndex = clip;
      _layersLoading = false;
      _selectedLayer = selected;
      _selectedLayerIndices.removeWhere(
        (index) => index < 0 || index >= layers.length,
      );
      if (_selectedLayerIndices.isEmpty) _layerMultiSelectMode = false;
      _transform = _selectedLayer == null
          ? null
          : document.layerTransform(clip, frame, _selectedLayer!);
      _alpha = _selectedLayer == null
          ? 100.0
          : (document.layerAlpha(clip, frame, _selectedLayer!) ?? 100.0);
    });
  }

  @override
  void _refreshAfterTimelineEdit({required int frame}) {
    final document = _document;
    if (document == null) return;
    setState(() {
      _frameCount = _readFrameCount();
      _frameIndex = frame.clamp(0, _frameCount - 1).toInt();
      if (_dockFrameLabelController != null) {
        _dockFrameLabelController!.text = document.frameLabel(
          _clipIndex,
          _frameIndex,
        );
      }
    });
    unawaited(_refreshLayers());
    _renderStage();
  }

  int _readFrameCount() {
    final document = _document;
    if (document == null) return 0;
    return document.currentFrameCount(_clipIndex);
  }
}
