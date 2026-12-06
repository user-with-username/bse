part of '../sc_editor_screen.dart';

mixin _ScEditorHistoryMixin on _ScEditorScreenStateBase {
  @override
  bool get _canUndoEditor => _undoHistory.isNotEmpty && !_historyBusy;

  @override
  bool get _canRedoEditor => _redoHistory.isNotEmpty && !_historyBusy;

  @override
  void _pushEditorHistory(
    String label, {
    required FutureOr<void> Function() undo,
    required FutureOr<void> Function() redo,
    String? mergeKey,
    VoidCallback? dispose,
  }) {
    if (_applyingHistory) return;
    final nextStateToken = _nextHistoryStateToken++;
    final canMerge =
        !_historyMergeBarrier &&
        mergeKey != null &&
        _undoHistory.isNotEmpty &&
        _undoHistory.last.mergeKey == mergeKey;
    if (canMerge) {
      final entry = _undoHistory.last;
      entry.redo = redo;
      entry.afterStateToken = nextStateToken;
    } else {
      _undoHistory.add(
        _EditorHistoryEntry(
          label: label,
          undo: undo,
          redo: redo,
          mergeKey: mergeKey,
          dispose: dispose,
          beforeStateToken: _historyStateToken,
          afterStateToken: nextStateToken,
        ),
      );
      if (_undoHistory.length > 80) {
        _releaseEditorHistoryEntry(_undoHistory.removeAt(0));
      }
    }
    _historyStateToken = nextStateToken;
    _historyMergeBarrier = false;
    for (final entry in _redoHistory) {
      _releaseEditorHistoryEntry(entry);
    }
    _redoHistory.clear();
    if (mounted) setState(() => _historyRevision++);
  }

  void _releaseEditorHistoryEntry(_EditorHistoryEntry entry) {
    try {
      entry.dispose?.call();
    } catch (_) {}
  }

  @override
  void _clearEditorHistory() {
    for (final entry in _undoHistory) {
      _releaseEditorHistoryEntry(entry);
    }
    for (final entry in _redoHistory) {
      _releaseEditorHistoryEntry(entry);
    }
    _undoHistory.clear();
    _redoHistory.clear();
    _historyStateToken = 0;
    _savedHistoryStateToken = 0;
    _nextHistoryStateToken = 1;
    _historyMergeBarrier = true;
  }

  @override
  Future<void> _undoEditor() async {
    if (!_canUndoEditor || _rendering || _clipLoading || _saving) return;
    final entry = _undoHistory.removeLast();
    setState(() {
      _historyBusy = true;
      _historyRevision++;
    });
    _applyingHistory = true;
    try {
      await entry.undo();
      _historyStateToken = entry.beforeStateToken;
      _historyMergeBarrier = true;
      _redoHistory.add(entry);
      await _refreshEditorAfterHistory();
      if (mounted) showEditorSnackBar(tr('sc_undoDone', args: [entry.label]));
    } catch (e) {
      _undoHistory.add(entry);
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    } finally {
      _applyingHistory = false;
      if (mounted)
        setState(() {
          _historyBusy = false;
          _historyRevision++;
        });
    }
  }

  @override
  Future<void> _redoEditor() async {
    if (!_canRedoEditor || _rendering || _clipLoading || _saving) return;
    final entry = _redoHistory.removeLast();
    setState(() {
      _historyBusy = true;
      _historyRevision++;
    });
    _applyingHistory = true;
    try {
      await entry.redo();
      _historyStateToken = entry.afterStateToken;
      _historyMergeBarrier = true;
      _undoHistory.add(entry);
      await _refreshEditorAfterHistory();
      if (mounted) showEditorSnackBar(tr('sc_redoDone', args: [entry.label]));
    } catch (e) {
      _redoHistory.add(entry);
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    } finally {
      _applyingHistory = false;
      if (mounted)
        setState(() {
          _historyBusy = false;
          _historyRevision++;
        });
    }
  }

  Future<void> _refreshEditorAfterHistory() async {
    final document = _document;
    if (document == null || !mounted) return;
    final count = document
        .currentFrameCount(_clipIndex)
        .clamp(1, 65535)
        .toInt();
    final nextFrame = _frameIndex.clamp(0, count - 1).toInt();
    final wasLoaded = _layersLoadedClipIndex == _clipIndex;
    final layers = wasLoaded
        ? await document.layersForAsync(_clipIndex)
        : const <ScLayerInfo>[];
    _invalidateAddPanelSymbols();
    if (wasLoaded) _ensureTimelineScrollControllers(layers.length);
    final selected = _selectedLayer == null || layers.isEmpty
        ? null
        : _selectedLayer!.clamp(0, layers.length - 1).toInt();
    setState(() {
      _frameCount = count;
      _frameIndex = nextFrame;
      _layers = layers;
      _layersLoadedClipIndex = wasLoaded ? _clipIndex : -1;
      _selectedLayer = selected;
      _transform = selected == null
          ? null
          : document.layerTransform(_clipIndex, nextFrame, selected);
      _alpha = selected == null
          ? 100.0
          : (document.layerAlpha(_clipIndex, nextFrame, selected) ?? 100.0);
      _selectedTimelineFrames.removeWhere(
        (frame) => frame < 0 || frame >= count,
      );
      _historyRevision++;
    });
    await _renderStage(maxDimension: 2048);
  }

  @override
  String _localizedError(Object error) {
    final raw = error.toString();
    final message = raw
        .replaceFirst(RegExp(r'^Bad state:\s*'), '')
        .replaceFirst(RegExp(r'^Invalid argument\(s\):\s*'), '');
    const knownErrors = <String, String>{
      'Failed to load .sc': 'sc_errorOpenDocument',
      'Failed to save .sc': 'sc_errorSaveDocument',
      'Path is null': 'sc_errorOpenDocument',
      'SC Editor is available on Android only': 'sc_errorAndroidOnly',
      'The .sc document is closed': 'sc_errorDocumentClosed',
      'This frame has no rasterizable bitmap content': 'sc_errorFrameNoBitmap',
      'Could not write the layer transform for this frame': 'sc_errorTransform',
      'Opacity must be between 0 and 100 percent': 'sc_errorOpacity',
      'Could not update layer visibility': 'sc_errorVisibility',
      'Could not rename layer': 'sc_errorRenameLayer',
      'Could not rename frame': 'sc_errorRenameFrame',
      'Frame rate must be between 1 and 120': 'sc_errorFrameRate',
      'The last frame cannot be deleted': 'sc_errorDeleteLastFrame',
      'Could not create MovieClip': 'sc_errorCreateMovieClip',
      'Invalid RGBA image data': 'sc_errorRgbaData',
      'Could not import image into this .sc file': 'sc_errorImportBitmap',
      'Could not import bitmap': 'sc_errorImportBitmap',
      'The selected item is not an editable Shape': 'sc_replaceImageNeedsShape',
      'Could not replace Shape contents with image': 'sc_errorReplaceShape',
      'Could not replace symbol contents': 'sc_errorReplaceSymbol',
      'Could not find source or target symbol': 'sc_replaceSymbolNotFound',
      'Source and target symbols must have the same type':
          'sc_errorReplaceType',
      'Source and target must be editable MovieClips': 'sc_errorReplaceSymbol',
      'Could not create vector Shape': 'sc_errorVectorShape',
      'Could not update vector Shape': 'sc_errorVectorShape',
      'Invalid save target': 'sc_errorSaveDocument',
      'Unknown error while saving .sc': 'sc_errorSaveDocument',
      'This SC version is newer than the versions supported by SupercellFlash':
          'sc_errorUnsupportedScVersion',
      'Unknown error while loading .sc': 'sc_errorOpenDocument',
    };
    for (final entry in knownErrors.entries) {
      if (message.contains(entry.key)) return tr(entry.value);
    }
    if (message.isEmpty) return tr('sc_operationFailed');
    return '${tr('sc_operationFailed')}: $message';
  }
}
