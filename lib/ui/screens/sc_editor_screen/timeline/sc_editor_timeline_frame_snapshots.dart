part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineFrameSnapshotsMixin on _ScEditorScreenStateBase {
  @override
  _ScFrameLayerSnapshot _captureLayerSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
    int layer,
  ) {
    final visible = document.isLayerVisible(clip, frame, layer);
    return _ScFrameLayerSnapshot(
      visible: visible,
      transform: visible ? document.layerTransform(clip, frame, layer) : null,
      alpha: visible
          ? (document.layerAlpha(clip, frame, layer) ?? 100.0)
          : 100.0,
    );
  }

  @override
  void _applyLayerSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
    int layer,
    _ScFrameLayerSnapshot snapshot,
  ) {
    final visibleNow = document.isLayerVisible(clip, frame, layer);
    if (snapshot.visible) {
      if (!visibleNow) document.setLayerVisible(clip, frame, layer, true);
      final transform = snapshot.transform;
      if (transform != null)
        document.setLayerTransform(clip, frame, layer, transform);
      document.setLayerAlpha(clip, frame, layer, snapshot.alpha);
    } else if (visibleNow) {
      document.setLayerVisible(clip, frame, layer, false);
    }
  }

  @override
  _ScFrameSnapshot _captureFrameSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
  ) {
    final layerCount = document.layerCountFor(clip);
    final states = <_ScFrameLayerSnapshot>[];
    for (var layer = 0; layer < layerCount; layer++) {
      final visible = document.isLayerVisible(clip, frame, layer);
      states.add(
        _ScFrameLayerSnapshot(
          visible: visible,
          transform: visible
              ? document.layerTransform(clip, frame, layer)
              : null,
          alpha: visible
              ? (document.layerAlpha(clip, frame, layer) ?? 100.0)
              : 100.0,
        ),
      );
    }
    return _ScFrameSnapshot(
      label: document.frameLabel(clip, frame),
      layers: states,
    );
  }

  @override
  void _applyFrameSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
    _ScFrameSnapshot snapshot,
  ) {
    final layerCount = document.layerCountFor(clip);
    for (
      var layer = 0;
      layer < layerCount && layer < snapshot.layers.length;
      layer++
    ) {
      final state = snapshot.layers[layer];
      final visibleNow = document.isLayerVisible(clip, frame, layer);
      if (state.visible) {
        if (!visibleNow) document.setLayerVisible(clip, frame, layer, true);
        final transform = state.transform;
        if (transform != null)
          document.setLayerTransform(clip, frame, layer, transform);
        document.setLayerAlpha(clip, frame, layer, state.alpha);
      } else if (visibleNow) {
        document.setLayerVisible(clip, frame, layer, false);
      }
    }
    document.setFrameLabel(clip, frame, snapshot.label);
  }

  @override
  int _insertFrameSnapshot(
    ScFlashDocument document,
    int clip,
    int index,
    _ScFrameSnapshot snapshot,
  ) {
    final count = document.currentFrameCount(clip);
    if (index >= count) {
      final added = document.addFrame(clip);
      if (added < 0) throw StateError(tr('sc_errorCreateFrame'));
      _applyFrameSnapshot(document, clip, added, snapshot);
      return added;
    }
    if (index == 0) {
      final firstBefore = _captureFrameSnapshot(document, clip, 0);
      final inserted = document.duplicateFrame(clip, 0);
      if (inserted != 1) throw StateError(tr('sc_errorDuplicateFrame'));
      _applyFrameSnapshot(document, clip, 1, firstBefore);
      _applyFrameSnapshot(document, clip, 0, snapshot);
      return 0;
    }
    final inserted = document.duplicateFrame(clip, index - 1);
    if (inserted != index) throw StateError(tr('sc_errorDuplicateFrame'));
    _applyFrameSnapshot(document, clip, inserted, snapshot);
    return inserted;
  }

  @override
  void _beginTimelineFrameRangeSelection(int frame) {
    if (frame < 0 || frame >= _frameCount) return;
    setState(() {
      _frameSelectionMode = true;
      _frameSelectionAnchor = frame;
      _selectedTimelineFrames
        ..clear()
        ..add(frame);
    });
  }

  @override
  void _selectTimelineFrameRange(int frame) {
    if (frame < 0 || frame >= _frameCount) return;
    final anchor = _frameSelectionAnchor ?? _frameIndex;
    final first = math.min(anchor, frame).toInt();
    final last = math.max(anchor, frame).toInt();
    setState(() {
      _frameSelectionMode = true;
      _frameSelectionAnchor = anchor;
      _selectedTimelineFrames
        ..clear()
        ..addAll(
          List<int>.generate(last - first + 1, (index) => first + index),
        );
    });
  }

  @override
  void _extendTimelineFrameRangeSelection(int extent) {
    if (_frameCount <= 0) return;
    final anchor = _frameSelectionAnchor;
    if (anchor == null) return;
    final end = extent.clamp(0, _frameCount - 1).toInt();
    final first = math.min(anchor, end).toInt();
    final last = math.max(anchor, end).toInt();
    setState(() {
      _selectedTimelineFrames
        ..clear()
        ..addAll(
          List<int>.generate(last - first + 1, (index) => first + index),
        );
    });
  }

  @override
  void _toggleTimelineFrameSelection(int frame) {
    if (frame < 0 || frame >= _frameCount) return;
    setState(() {
      _frameSelectionMode = true;
      if (_selectedTimelineFrames.contains(frame)) {
        _selectedTimelineFrames.remove(frame);
      } else {
        _selectedTimelineFrames.add(frame);
      }
      _frameSelectionAnchor ??= frame;
      if (_selectedTimelineFrames.isEmpty) _frameSelectionAnchor = null;
    });
  }

  @override
  void _clearTimelineFrameSelection() {
    if (_selectedTimelineFrames.isEmpty &&
        _frameSelectionAnchor == null &&
        !_frameSelectionMode)
      return;
    setState(() {
      _selectedTimelineFrames.clear();
      _frameSelectionAnchor = null;
      _frameSelectionMode = false;
    });
  }

  @override
  void _copySelectedTimelineFrames() {
    final document = _document;
    if (document == null || _selectedTimelineFrames.isEmpty) return;
    final selected = _selectedTimelineFrames.toList()..sort();
    _frameClipboard = selected
        .map((frame) => _captureFrameSnapshot(document, _clipIndex, frame))
        .toList(growable: false);
    showEditorSnackBar(
      tr('sc_framesCopied', args: [_frameClipboard.length.toString()]),
    );
  }

  @override
  void _cutSelectedTimelineFrames() {
    if (_selectedTimelineFrames.isEmpty) return;
    _copySelectedTimelineFrames();
    _deleteSelectedTimelineFrames();
  }
}
