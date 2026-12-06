part of '../sc_editor_screen.dart';

mixin _ScEditorPanelCacheMixin on _ScEditorScreenStateBase {
  @override
  String _stageFrameCacheKey(int clip, int frame, int maxDimension) =>
      '$_stageFrameCacheEpoch:$clip:$frame:$maxDimension';

  @override
  void _clearStageFrameCache() {
    _stageFrameCacheEpoch++;
    _clipPreloadTicket++;
    _clipPreloading = false;
    _clipPreloadFrame = 0;
    _clipPreloadFrameCount = 0;
    _playbackFramesPrepared = false;
    for (final entry in _stageFrameCache.values) {
      entry.image?.dispose();
    }
    _stageFrameCache.clear();
    _preRenderedStageFrames.clear();
    _preRenderedDiskBytes = 0;
    _stageFrameCacheBytes = 0;
    final directory = _stageFrameCacheDirectory;
    _stageFrameCacheDirectory = null;
    if (directory != null) {
      unawaited(directory.delete(recursive: true).catchError((_) => directory));
    }
  }

  @override
  _CachedStageFrame? _takeStageFrameCache(String key) {
    final entry = _stageFrameCache.remove(key);
    if (entry == null) return null;

    _stageFrameCache[key] = entry;
    return entry;
  }

  @override
  bool _storeStageFrameCache(String key, ScRenderedFrame frame) {
    final entry = _CachedStageFrame.fromRendered(frame);
    if (entry.byteSize > _stageFrameCacheLimitBytes) return false;
    final previous = _stageFrameCache.remove(key);
    if (previous != null) {
      _stageFrameCacheBytes -= previous.byteSize;
      previous.image?.dispose();
    }
    _stageFrameCache[key] = entry;
    _stageFrameCacheBytes += entry.byteSize;
    while (_stageFrameCache.isNotEmpty &&
        (_stageFrameCacheBytes > _stageFrameCacheLimitBytes ||
            _stageFrameCache.length > _stageFrameCacheLimitEntries)) {
      final oldestKey = _stageFrameCache.keys.first;
      final oldest = _stageFrameCache.remove(oldestKey)!;
      _stageFrameCacheBytes -= oldest.byteSize;
      oldest.image?.dispose();
    }
    return true;
  }

  @override
  void _setActiveDockPanel(String? panel) {
    _activeDockPanel = panel;
    if (_dockPanelNotifier.value != panel) _dockPanelNotifier.value = panel;
  }

  @override
  void _invalidateAddPanelSymbols() {
    _addPanelSymbolsNotifier.value = null;
    _addPanelSymbolsBuildTicket++;
  }

  @override
  void _prepareAddPanelSymbols() {
    final document = _document;
    if (document == null || _addPanelSymbolsNotifier.value != null) return;
    final ticket = ++_addPanelSymbolsBuildTicket;

    final cachedSymbols = document.stageSymbols;
    scheduleMicrotask(() {
      if (!mounted ||
          _document != document ||
          ticket != _addPanelSymbolsBuildTicket)
        return;
      _addPanelSymbolsNotifier.value = cachedSymbols;
    });
  }
}
