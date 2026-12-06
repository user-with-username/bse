part of '../sc_editor_screen.dart';

mixin _ScEditorScreenViewMixin on _ScEditorScreenStateBase {
  @override
  Widget build(BuildContext context) {
    final hasTimeline = _document != null && _document!.movieClips.isNotEmpty;
    return Scaffold(
      backgroundColor: widget.theme.bg,
      body: SafeArea(
        child: PopScope(
          canPop: _allowEditorPop,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) unawaited(_handleSystemBack());
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: _saving || _clipLoading || _shapeProcessing,
                  child: isLoading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: widget.theme.textSecondary,
                          ),
                        )
                      : errorMessage != null
                      ? _errorBody(errorMessage!)
                      : Column(
                          children: [
                            _buildHeader(),
                            if (hasTimeline)
                              Expanded(
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: ValueListenableBuilder<int>(
                                        valueListenable: _stageRevisionNotifier,
                                        builder: (context, revision, child) =>
                                            IgnorePointer(
                                              ignoring:
                                                  _clipLoading ||
                                                  (_rendering && !_playing) ||
                                                  _stageDragFinishPending,
                                              child: RepaintBoundary(
                                                child: _buildStage(),
                                              ),
                                            ),
                                      ),
                                    ),
                                    ValueListenableBuilder<String?>(
                                      valueListenable: _dockPanelNotifier,
                                      builder: (context, activePanel, child) {
                                        if (_animationStudioOpen) {
                                          return (_clipLoading ||
                                                  _shapeProcessing)
                                              ? _buildPanelLoadingPlaceholder()
                                              : _buildAnimationStudioPanel();
                                        }
                                        if (activePanel == null)
                                          return const SizedBox.shrink();
                                        final busy =
                                            _clipLoading || _shapeProcessing;
                                        if (busy && activePanel != 'add') {
                                          return _buildPanelLoadingPlaceholder();
                                        }
                                        return _buildNavigationPanel();
                                      },
                                    ),
                                    ValueListenableBuilder<String?>(
                                      valueListenable: _dockPanelNotifier,
                                      builder: (context, activePanel, child) =>
                                          _buildBottomDock(),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Expanded(child: _buildSymbolLibrary()),
                          ],
                        ),
                ),
              ),
              if (_clipLoading || _shapeProcessing)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: widget.theme.isDark ? 0.30 : 0.16,
                    ),
                    child: Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 260),
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: widget.theme.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: widget.theme.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.20),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                value:
                                    _clipLoading &&
                                        _clipPreloading &&
                                        _clipPreloadFrameCount > 0
                                    ? (_clipPreloadFrame /
                                              _clipPreloadFrameCount)
                                          .clamp(0.0, 1.0)
                                          .toDouble()
                                    : null,
                                strokeWidth: 2.4,
                                color: widget.theme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _shapeProcessing
                                  ? (_shapeProcessingMessage ??
                                        tr('sc_processingShape'))
                                  : tr('sc_clipPreparing'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: widget.theme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_clipLoading &&
                                _clipPreloading &&
                                _clipPreloadFrameCount > 0) ...[
                              const SizedBox(height: 7),
                              Text(
                                '$_clipPreloadFrame / $_clipPreloadFrameCount',
                                style: TextStyle(
                                  color: widget.theme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (_saving)
                Positioned.fill(
                  child: ColoredBox(
                    color: widget.theme.bg.withValues(alpha: 0.42),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: widget.theme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: widget.theme.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: widget.theme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              tr(
                                _savePhase == 'document'
                                    ? 'sc_savingDocument'
                                    : 'sc_copyingWorkspace',
                              ),
                              style: TextStyle(
                                color: widget.theme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr('sc_savingHint'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: widget.theme.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanelLoadingPlaceholder() => Container(
    height: _animationStudioOpen
        ? _scAnimationStudioPanelHeight(context)
        : (MediaQuery.sizeOf(context).height * 0.34)
              .clamp(72.0, 286.0)
              .toDouble(),
    decoration: BoxDecoration(
      color: widget.theme.surface,
      border: Border(top: BorderSide(color: widget.theme.border)),
    ),
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: widget.theme.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            tr('sc_editorBusy'),
            style: TextStyle(color: widget.theme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    ),
  );
  Widget _errorBody(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 42,
            color: widget.theme.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: widget.theme.textSecondary),
          ),
          const SizedBox(height: 18),
          OutlinedButton(onPressed: open, child: Text(tr('sc_retry'))),
        ],
      ),
    ),
  );
}
