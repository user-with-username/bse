part of '../sc_editor_screen.dart';

mixin _ScEditorStageImageUiMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildStageImageArea(BoxConstraints constraints) {
    final image = _stageImage!;
    final width = constraints.maxWidth;
    final viewportHeight = constraints.maxHeight;
    if (!width.isFinite ||
        !viewportHeight.isFinite ||
        width <= 0 ||
        viewportHeight <= 0) {
      return const SizedBox.shrink();
    }

    final fitScale = width / image.width;
    final canvasHeight = image.height * fitScale;
    if (!fitScale.isFinite ||
        fitScale <= 0 ||
        !canvasHeight.isFinite ||
        canvasHeight <= 0) {
      return const SizedBox.shrink();
    }
    _stageLastFitScale = fitScale;
    _stageLastFitScaleY = fitScale;

    final imageBounds = _selectedBoundsInImage();
    final selectionBounds = imageBounds == null
        ? null
        : Rect.fromLTRB(
            imageBounds.left * fitScale,
            imageBounds.top * fitScale,
            imageBounds.right * fitScale,
            imageBounds.bottom * fitScale,
          );
    final dragPreview = _stageDragPreviewImage;
    final dragUnderlay = _stageDragUnderlayImage;
    final dragRect = _stageDragPreviewRect;
    final stageTextFields = dragUnderlay == null
        ? _stageTextFields
        : (_stageDragUnderlayTextFields ?? const <ScRenderedTextField>[]);
    final stageMaskPaths = dragUnderlay == null
        ? _stageMaskPaths
        : _stageDragUnderlayMaskPaths;
    final dragTextFields =
        _stageDragPreviewTextFields ?? const <ScRenderedTextField>[];
    final dragTextMaskPaths = _stageDragPreviewMaskPaths;
    final double zoom = _stageTransformController.value
        .getMaxScaleOnAxis()
        .clamp(0.01, 100.0)
        .toDouble();

    return SizedBox(
      width: width,
      height: viewportHeight,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) => _stagePointerDown(event, fitScale),
        onPointerMove: (event) => _stagePointerMove(event, fitScale),
        onPointerUp: _stagePointerEnd,
        onPointerCancel: _stagePointerEnd,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: () =>
              _stageTransformController.value = Matrix4.identity(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _stageTransformController,
                    builder: (context, _) => CustomPaint(
                      painter: _InfiniteCheckerPainter(
                        theme: widget.theme,
                        transform: _stageTransformController.value,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: InteractiveViewer(
                  transformationController: _stageTransformController,
                  constrained: false,
                  panEnabled: false,
                  scaleEnabled: true,
                  onInteractionEnd: (_) => _scheduleStageQualityUpgrade(),
                  minScale: 0.35,
                  maxScale: 8,
                  boundaryMargin: const EdgeInsets.all(100000),
                  clipBehavior: Clip.none,
                  child: SizedBox(
                    key: _stageImageKey,
                    width: width,
                    height: canvasHeight,
                    child: ValueListenableBuilder<Offset>(
                      valueListenable: _stageVisualOffsetNotifier,
                      builder: (context, visualOffset, _) {
                        return Transform.translate(
                          offset: visualOffset,
                          child: Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: RawImage(
                                    image: dragUnderlay ?? image,
                                    fit: BoxFit.fill,
                                    filterQuality: FilterQuality.high,
                                  ),
                                ),
                              ),
                              if (stageTextFields.isNotEmpty)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _ScTextFieldOverlayPainter(
                                        textFields: stageTextFields,
                                        maskPaths: stageMaskPaths,
                                        originX: _stageOriginX,
                                        originY: _stageOriginY,
                                        pixelsPerSceneUnit:
                                            _stageRenderScale * fitScale,
                                      ),
                                    ),
                                  ),
                                ),
                              if (dragPreview != null &&
                                  dragRect != null &&
                                  dragUnderlay != null)
                                ValueListenableBuilder<Rect?>(
                                  valueListenable:
                                      _stageResizePreviewRectNotifier,
                                  builder: (context, resizeRect, _) {
                                    return ValueListenableBuilder<Offset>(
                                      valueListenable: _stageDragDeltaNotifier,
                                      builder: (context, delta, _) {
                                        final offset = delta / zoom;
                                        return Positioned.fromRect(
                                          rect:
                                              resizeRect ??
                                              dragRect.shift(offset),
                                          child: IgnorePointer(
                                            child: RepaintBoundary(
                                              child: RawImage(
                                                image: dragPreview,
                                                fit: BoxFit.fill,
                                                filterQuality:
                                                    FilterQuality.high,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              if (dragTextFields.isNotEmpty &&
                                  dragUnderlay != null)
                                ValueListenableBuilder<Rect?>(
                                  valueListenable:
                                      _stageResizePreviewRectNotifier,
                                  builder: (context, resizeRect, _) {
                                    final initialBounds =
                                        _stageResizeInitialBoundsInImage;
                                    final previewBounds =
                                        _stageResizePreviewBoundsInImage;
                                    final resizeScaleX =
                                        initialBounds != null &&
                                            previewBounds != null &&
                                            initialBounds.width > 0
                                        ? previewBounds.width /
                                              initialBounds.width
                                        : 1.0;
                                    final resizeScaleY =
                                        initialBounds != null &&
                                            previewBounds != null &&
                                            initialBounds.height > 0
                                        ? previewBounds.height /
                                              initialBounds.height
                                        : 1.0;
                                    return ValueListenableBuilder<Offset>(
                                      valueListenable: _stageDragDeltaNotifier,
                                      builder: (context, delta, _) {
                                        final pixelsPerSceneUnit =
                                            _stageRenderScale * fitScale * zoom;
                                        final sceneTranslation =
                                            pixelsPerSceneUnit > 0
                                            ? Offset(
                                                delta.dx / pixelsPerSceneUnit,
                                                delta.dy / pixelsPerSceneUnit,
                                              )
                                            : Offset.zero;
                                        return Positioned.fill(
                                          child: IgnorePointer(
                                            child: CustomPaint(
                                              painter: _ScTextFieldOverlayPainter(
                                                textFields: dragTextFields,
                                                maskPaths: dragTextMaskPaths,
                                                originX: _stageOriginX,
                                                originY: _stageOriginY,
                                                pixelsPerSceneUnit:
                                                    _stageRenderScale *
                                                    fitScale,
                                                sceneTranslation:
                                                    sceneTranslation,
                                                sceneScaleX: resizeScaleX,
                                                sceneScaleY: resizeScaleY,
                                                sceneScaleAnchor:
                                                    resizeRect != null &&
                                                        initialBounds != null &&
                                                        previewBounds != null
                                                    ? _stageResizeAnchorInScene
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              if (selectionBounds != null)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: ValueListenableBuilder<Rect?>(
                                      valueListenable:
                                          _stageResizePreviewRectNotifier,
                                      builder: (context, resizeRect, _) {
                                        return ValueListenableBuilder<Offset>(
                                          valueListenable:
                                              _stageDragDeltaNotifier,
                                          builder: (context, delta, _) {
                                            final offset = delta / zoom;
                                            return CustomPaint(
                                              painter:
                                                  _ScSelectionOutlinePainter(
                                                    bounds:
                                                        resizeRect ??
                                                        selectionBounds.shift(
                                                          offset,
                                                        ),
                                                    color: widget
                                                        .theme
                                                        .textPrimary,
                                                  ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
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

  @override
  Widget _buildStageFallback() {
    if (_rendering) {
      return Center(
        child: CircularProgressIndicator(color: widget.theme.textSecondary),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _stageError != null
                  ? Icons.error_outline
                  : Icons.layers_clear_outlined,
              size: 30,
              color: widget.theme.textSecondary,
            ),
            const SizedBox(height: 10),
            Text(
              _stageError != null
                  ? tr('sc_renderFrameFailed')
                  : _stageDiagnostics.hasWarnings
                  ? tr('sc_renderContentFailed')
                  : tr('sc_emptyFrame'),
              textAlign: TextAlign.center,
              style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
            ),
            if (_stageError != null || _stageDiagnostics.hasWarnings) ...[
              const SizedBox(height: 6),
              Text(
                _stageError ??
                    _stageDiagnostics.describe(language: widget.language),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: widget.theme.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
