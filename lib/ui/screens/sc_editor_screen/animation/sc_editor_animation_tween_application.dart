part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationTweenApplicationMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _applyAnimationTween(
    _AnimationStudioResult options,
    int layerIndex,
  ) async {
    final document = _document;
    final startFrameValue = _animationStartFrame;
    final endFrameValue = _animationEndFrame;
    if (document == null ||
        startFrameValue == null ||
        endFrameValue == null ||
        startFrameValue >= endFrameValue) {
      showEditorSnackBar(tr('sc_animationNeedTwoPoses'), isError: true);
      return;
    }
    if (layerIndex < 0 || layerIndex >= _layers.length) return;

    var startFrame = startFrameValue;
    var endFrame = endFrameValue;
    if (endFrame >= document.currentFrameCount(_clipIndex)) {
      showEditorSnackBar(tr('sc_animationNeedTwoPoses'), isError: true);
      return;
    }
    if (!document.isLayerVisible(_clipIndex, startFrame, layerIndex) ||
        !document.isLayerVisible(_clipIndex, endFrame, layerIndex)) {
      showEditorSnackBar(tr('sc_animationPoseNotVisible'), isError: true);
      return;
    }

    final startTransform = document.layerTransform(
      _clipIndex,
      startFrame,
      layerIndex,
    );
    final endTransform = document.layerTransform(
      _clipIndex,
      endFrame,
      layerIndex,
    );
    if (startTransform == null || endTransform == null) {
      showEditorSnackBar(tr('sc_animationPoseNotVisible'), isError: true);
      return;
    }
    final startAlpha =
        document.layerAlpha(_clipIndex, startFrame, layerIndex) ?? 100.0;
    final endAlpha =
        document.layerAlpha(_clipIndex, endFrame, layerIndex) ?? 100.0;
    if (!_animationHasSelectedChanges(
      startTransform,
      endTransform,
      startAlpha,
      endAlpha,
      x: options.includeX,
      y: options.includeY,
      rotation: options.includeRotation,
      scaleX: options.includeScaleX,
      scaleY: options.includeScaleY,
      shear: options.includeShear,
      alpha: options.includeAlpha,
    )) {
      showEditorSnackBar(tr('sc_animationNoChange'), isError: true);
      return;
    }
    if (endFrame - startFrame > 600) {
      showEditorSnackBar(tr('sc_tweenTooLong'), isError: true);
      return;
    }

    final historyClip = _clipIndex;
    final historyBeforeCount = document.currentFrameCount(historyClip);
    final historyBeforeStartMarker = _animationStartFrame;
    final historyBeforeEndMarker = _animationEndFrame;
    final historyBeforeFrames = <_ScFrameLayerSnapshot>[
      for (var frame = startFrame; frame <= endFrame; frame++)
        _captureLayerSnapshot(document, historyClip, frame, layerIndex),
    ];
    final historyBeforeLabels = <String>[
      for (var frame = startFrame; frame <= endFrame; frame++)
        document.frameLabel(historyClip, frame),
    ];

    final snapshots = <int, _AnimationFrameSnapshot>{};
    for (var frame = startFrame + 1; frame < endFrame; frame++) {
      final visible = document.isLayerVisible(_clipIndex, frame, layerIndex);
      snapshots[frame] = _AnimationFrameSnapshot(
        visible: visible,
        transform: visible
            ? document.layerTransform(_clipIndex, frame, layerIndex)
            : null,
        alpha: visible
            ? (document.layerAlpha(_clipIndex, frame, layerIndex) ?? 100.0)
            : 100.0,
      );
    }

    var insertedFrames = 0;
    var completed = false;
    final startParts = _decomposeTweenTransform(startTransform);
    try {
      while (endFrame - startFrame < 2) {
        final inserted = document.duplicateFrame(_clipIndex, startFrame);
        if (inserted < 0) throw StateError(tr('sc_tweenInsertFrameFailed'));
        insertedFrames++;
        endFrame++;
      }

      final rotationTarget = options.includeRotation
          ? null
          : startParts.rotation;
      for (var frame = startFrame + 1; frame < endFrame; frame++) {
        if (!document.isLayerVisible(_clipIndex, frame, layerIndex)) {
          _ensureLayerVisibleAtFrame(layerIndex, frame);
        }
        final rawT = (frame - startFrame) / (endFrame - startFrame);
        final eased = _tweenEase(
          rawT,
          options.ease,
          customX1: options.easeX1,
          customY1: options.easeY1,
          customX2: options.easeX2,
          customY2: options.easeY2,
        ).clamp(-0.25, 1.25).toDouble();
        var value = _interpolateTweenTransform(
          startTransform,
          endTransform,
          eased,
          rotationMode: options.rotationMode,
          interpolateX: options.includeX,
          interpolateY: options.includeY,
          interpolateScaleX: options.includeScaleX,
          interpolateScaleY: options.includeScaleY,
          interpolateShear: options.includeShear,
          arcAmount:
              options.tweenKind == 'motion' &&
                  options.includeX &&
                  options.includeY
              ? options.arcAmount
              : 0,
          orientToPath:
              options.orientToPath &&
              options.includeRotation &&
              options.includeX &&
              options.includeY,
          targetRotationRadians: rotationTarget,
        );
        _setLayerTransformWithinStage(
          document,
          _clipIndex,
          frame,
          layerIndex,
          value,
        );
        final alpha = options.includeAlpha
            ? startAlpha + (endAlpha - startAlpha) * eased
            : startAlpha;
        document.setLayerAlpha(
          _clipIndex,
          frame,
          layerIndex,
          alpha.clamp(0.0, 100.0).toDouble(),
        );
        if ((frame - startFrame) % 12 == 0) {
          await Future<void>.delayed(Duration.zero);
        }
      }

      final verifyFrame =
          startFrame +
          ((endFrame - startFrame) / 2)
              .round()
              .clamp(1, endFrame - startFrame - 1)
              .toInt();
      final verified = document.layerTransform(
        _clipIndex,
        verifyFrame,
        layerIndex,
      );
      if (verified == null)
        throw StateError(tr('sc_tweenWriteVerificationFailed'));
      completed = true;
    } catch (e) {
      _rollbackFailedTween(
        document,
        _clipIndex,
        startFrame,
        insertedFrames,
        layerIndex,
        snapshots,
      );
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }

    if (!completed || !mounted) return;
    final historyAfterCount = document.currentFrameCount(historyClip);
    final historyAfterFrames = <_ScFrameLayerSnapshot>[
      for (var frame = startFrame; frame <= endFrame; frame++)
        _captureLayerSnapshot(document, historyClip, frame, layerIndex),
    ];
    final historyAfterLabels = <String>[
      for (var frame = startFrame; frame <= endFrame; frame++)
        document.frameLabel(historyClip, frame),
    ];
    _pushEditorHistory(
      tr('sc_createTween'),
      undo: () {
        while (document.currentFrameCount(historyClip) > historyBeforeCount) {
          document.deleteFrame(historyClip, startFrame + 1);
        }
        for (var i = 0; i < historyBeforeFrames.length; i++) {
          _applyLayerSnapshot(
            document,
            historyClip,
            startFrame + i,
            layerIndex,
            historyBeforeFrames[i],
          );
          document.setFrameLabel(
            historyClip,
            startFrame + i,
            historyBeforeLabels[i],
          );
        }
        _animationStartFrame = historyBeforeStartMarker;
        _animationEndFrame = historyBeforeEndMarker;
      },
      redo: () {
        while (document.currentFrameCount(historyClip) < historyAfterCount) {
          final offset =
              document.currentFrameCount(historyClip) - historyBeforeCount;
          final sourceFrame = startFrame + offset;
          final inserted = document.duplicateFrame(historyClip, sourceFrame);
          if (inserted < 0) throw StateError(tr('sc_errorDuplicateFrame'));
        }
        for (var i = 0; i < historyAfterFrames.length; i++) {
          _applyLayerSnapshot(
            document,
            historyClip,
            startFrame + i,
            layerIndex,
            historyAfterFrames[i],
          );
          document.setFrameLabel(
            historyClip,
            startFrame + i,
            historyAfterLabels[i],
          );
        }
        _animationStartFrame = startFrame;
        _animationEndFrame = endFrame;
      },
    );
    _animationStartFrame = startFrame;
    _animationEndFrame = endFrame;
    final previewFrame = (startFrame + 1).clamp(0, endFrame).toInt();
    setState(() {
      _frameCount = document.currentFrameCount(_clipIndex);
      _frameIndex = previewFrame;
      _selectedLayer = layerIndex;
      _animationTab = 0;
      _selectedTimelineFrames.clear();
      _frameSelectionMode = false;
      _transform = document.layerTransform(
        _clipIndex,
        previewFrame,
        layerIndex,
      );
      _alpha =
          document.layerAlpha(_clipIndex, previewFrame, layerIndex) ??
          startAlpha;
      _justRecordedAnimation = true;
    });
    await _refreshLayers();
    await _renderStage(maxDimension: 2048);
    if (mounted) {
      showEditorSnackBar(
        tr(
          'sc_animationTweenCreated',
          args: [(endFrame - startFrame - 1).toString()],
        ),
      );
    }
  }
}
