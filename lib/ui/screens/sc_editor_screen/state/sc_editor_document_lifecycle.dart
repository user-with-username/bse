part of '../sc_editor_screen.dart';

mixin _ScEditorDocumentLifecycleMixin on _ScEditorScreenStateBase {
  @override
  Future<void> open() async {
    _backgroundClipCacheDisabledForSession = false;
    _clearStageFrameCache();
    _stageViewportAspect = 0.0;
    _stageViewportAspectDocument = null;
    _pendingStageViewportAspect = null;
    _pendingStageViewportAspectDocument = null;
    _stageViewportAspectChangePending = false;
    _stageQualityRenderTimer?.cancel();
    _stageQualityRenderTimer = null;
    _stageQualityDimension = 2048;
    _stageImageQualityDimension = 2048;
    _stageImageFrameIndex = -1;
    _stageImageRevision++;
    _stageLastSelectionBoundsInImage = null;
    _stageLastSelectionDocument = null;
    _stageLastSelectionImageRevision = -1;
    _stageTransformController.value = Matrix4.identity();
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final document = await ScFlashDocument.open(widget.filePath);
      if (!mounted) {
        document.close();
        return;
      }
      _clearEditorHistory();
      _selectedTimelineFrames.clear();
      _frameSelectionMode = false;
      _invalidateAddPanelSymbols();
      setState(() {
        _document = document;
        _historyRevision++;
        isLoading = false;
      });
      if (document.movieClips.isNotEmpty) {
        _scheduleAllMovieClipBackgroundPreparation(
          document,
          document.sourcePath,
          activeClipIndex: 0,
          includeCurrentClip: false,
        );
        await _activateClip(0, render: true);
      } else {
        setState(() {
          _stageError = tr('sc_noMovieClipTimeline');
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = _localizedError(e);
        isLoading = false;
      });
    }
  }

  @override
  void edit(EditIntent intent) {
    switch (intent.target) {
      case 'frame':
        if (intent.value is int) _selectFrame(intent.value as int);
        break;
      case 'layer':
        if (intent.value is int) _selectLayer(intent.value as int);
        break;
      case 'save':
        save();
        break;
    }
  }

  @override
  Future<void> save() async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    final selectedOptions = await _showScEditorSaveOptionsDialog(
      context: context,
      theme: widget.theme,
      language: widget.language,
      fileName: widget.fileName,
      document: document,
    );
    if (selectedOptions == null || !mounted || _document != document) return;
    _stopPlayback();
    _renderTicket++;
    _stageLongPressTimer?.cancel();
    _stageLongPressTimer = null;
    _stagePointers.clear();
    _stageInteractionActive = false;
    _stageDragFinishPending = false;
    _lastStagePointer = null;
    setState(() {
      _saving = true;
      _savePhase = 'document';
    });
    try {
      await document.saveAsync(widget.filePath, options: selectedOptions);

      _backgroundClipCacheDisabledForSession = false;
      final savedFile = File(widget.filePath);
      if (!await savedFile.exists()) throw StateError('Failed to save .sc');

      _scheduleAllMovieClipBackgroundPreparation(document, widget.filePath);
      if (mounted) {
        setState(() => _savePhase = 'workspace');
        await Future<void>.delayed(Duration.zero);
      }
      final workspace = WorkspaceFs();
      final contentManager = ContentJsonManager(
        widget.projectDirectoryUri,
        workspace,
      );
      final resourceDirectoryUri = await contentManager
          .ensureResourceDirectoryUri(widget.fullPath);

      final stem = widget.fileName.replaceFirst(
        RegExp(r'\.sc$', caseSensitive: false),
        '',
      );
      final escapedStem = RegExp.escape(stem);
      final textureCompanion = RegExp(
        '^$escapedStem(?:_(?:(?:highres|lowres)_)?tex\\.sc|(?:_lowres)?_\\d+\\.(?:bin|ktx|zktx|sctx))${String.fromCharCode(36)}',
        caseSensitive: false,
      );
      final localDirectory = Directory(File(widget.filePath).parent.path);
      if (await localDirectory.exists()) {
        await for (final entity in localDirectory.list(followLinks: false)) {
          if (entity is! File) continue;
          final name = entity.uri.pathSegments.isEmpty
              ? ''
              : entity.uri.pathSegments.last;
          if (!textureCompanion.hasMatch(name)) continue;
          final alreadyInWorkspace = await workspace.exists(
            resourceDirectoryUri,
            name,
          );
          if (_externalTextureArtifactsDirty || !alreadyInWorkspace) {
            await workspace.writeFile(resourceDirectoryUri, name, entity.path);
          }
        }
      }

      await workspace.writeFile(
        resourceDirectoryUri,
        widget.fileName,
        savedFile.path,
      );
      _externalTextureArtifactsDirty = false;
      _savedHistoryStateToken = _historyStateToken;
      _historyMergeBarrier = true;
      if (mounted) setState(() => _historyRevision++);
      showEditorSnackBar(tr('sc_fileSavedToProject'));
    } on WorkspaceStreamingUnavailableException {
      showEditorSnackBar(tr('sc_saveProjectCopyUnavailable'), isError: true);
    } catch (e) {
      showEditorSnackBar(
        "${tr('sc_saveFailed')}: ${_localizedError(e)}",
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool get _hasUnsavedChanges =>
      _historyStateToken != _savedHistoryStateToken ||
      _externalTextureArtifactsDirty;

  Future<void> _handleSystemBack() async {
    if (!mounted || _allowEditorPop || _closeRequestActive) return;
    if (_saving || _rendering || _clipLoading || _shapeProcessing) {
      showEditorSnackBar(tr('sc_editorBusy'));
      return;
    }
    final now = DateTime.now();
    final previous = _lastSystemBackAt;
    if (previous == null ||
        now.difference(previous) > const Duration(seconds: 2)) {
      _lastSystemBackAt = now;
      showEditorSnackBar(tr('editor_backAgainToClose'));
      return;
    }
    _lastSystemBackAt = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await _requestEditorClose();
  }

  Future<void> _requestEditorClose() async {
    if (!mounted || _allowEditorPop || _closeRequestActive) return;
    _lastSystemBackAt = null;
    if (_saving || _rendering || _clipLoading || _shapeProcessing) {
      showEditorSnackBar(tr('sc_editorBusy'));
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _closeRequestActive = true;
    try {
      if (!_hasUnsavedChanges) {
        _popEditorRoute();
        return;
      }
      final choice = await showEditorExitDialog(
        context: context,
        theme: widget.theme,
        language: widget.language,
      );
      if (!mounted || choice == EditorExitChoice.cancel) return;
      if (choice == EditorExitChoice.save) {
        await save();
        if (!mounted || _hasUnsavedChanges) return;
      }
      _popEditorRoute();
    } finally {
      _closeRequestActive = false;
    }
  }

  void _popEditorRoute() {
    if (!mounted || _allowEditorPop) return;
    setState(() => _allowEditorPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  void _scheduleAllMovieClipBackgroundPreparation(
    ScFlashDocument document,
    String sourcePath, {
    int? activeClipIndex,
    bool includeCurrentClip = true,
  }) {
    final requestedActiveIndex = activeClipIndex ?? _clipIndex;
    final currentClipIndex =
        requestedActiveIndex >= 0 &&
            requestedActiveIndex < document.movieClips.length
        ? requestedActiveIndex
        : -1;
    final clips = <int>[
      if (includeCurrentClip &&
          currentClipIndex >= 0 &&
          document.movieClips[currentClipIndex].frameCount > 1)
        currentClipIndex,
      ...document.movieClips
          .where(
            (clip) =>
                clip.frameCount > 1 &&
                (includeCurrentClip || clip.index != currentClipIndex),
          )
          .map((clip) => clip.index),
    ];
    if (clips.isEmpty) return;

    unawaited(
      ScClipBackgroundPreparer.scheduleDocument(
        sourcePath,
        clips,
        maxDimension: 2048,
      ).then<void>((_) {}).catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _playTimer = null;
    _stageLongPressTimer?.cancel();
    _stageLongPressTimer = null;
    _stageQualityRenderTimer?.cancel();
    _stageQualityRenderTimer = null;
    _playing = false;
    _stageInteractionActive = false;
    _renderTicket++;
    _clipActivationTicket++;
    _clearStageFrameCache();
    _stageImage?.dispose();
    _stageTextFields = const <ScRenderedTextField>[];
    _stageMaskPaths = const <int, ui.Path>{};
    _stageTransformController.dispose();
    _dockPanelNotifier.dispose();
    _playbackFrameIndexNotifier.dispose();
    _renderBusyNotifier.dispose();
    _stageRevisionNotifier.dispose();
    _addPanelSymbolsNotifier.dispose();
    _stageDragDeltaNotifier.dispose();
    _stageResizePreviewRectNotifier.dispose();
    _stageVisualOffsetNotifier.dispose();
    _stageDragPreviewImage?.dispose();
    _stageDragUnderlayImage?.dispose();
    _stageDragPreviewTextFields = null;
    _stageDragUnderlayTextFields = null;
    _stageDragPreviewMaskPaths = const <int, ui.Path>{};
    _stageDragUnderlayMaskPaths = const <int, ui.Path>{};
    _dockFrameLabelController?.dispose();
    _timelineRulerScrollController?.dispose();
    for (final controller in _timelineLayerScrollControllers.values) {
      controller.dispose();
    }
    _timelineLayerScrollControllers.clear();
    _clearEditorHistory();
    _document?.close();
    super.dispose();
  }
}
