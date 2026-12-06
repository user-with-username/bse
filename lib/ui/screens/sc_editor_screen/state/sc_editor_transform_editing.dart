part of '../sc_editor_screen.dart';

mixin _ScEditorTransformEditingMixin on _ScEditorScreenStateBase {
  @override
  void _updatePosition({double? x, double? y}) {
    final transform = _transform;
    final layer = _selectedLayer;
    if (transform == null || layer == null) return;
    final updated = transform.withPosition(x: x, y: y);
    _writeTransform(updated);
  }

  @override
  void _updateScaleRotation({
    double? scaleX,
    double? scaleY,
    double? rotation,
  }) {
    final transform = _transform;
    if (transform == null) return;
    _writeTransform(
      transform.withScaleRotation(
        scaleX: scaleX,
        scaleY: scaleY,
        rotationDegrees: rotation,
      ),
    );
  }

  @override
  void _updateShear(double value) {
    final transform = _transform;
    if (transform == null) return;
    _writeTransform(transform.withShear(value));
  }

  @override
  void _updateAlpha(double value) {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    final layer = _selectedLayer;
    if (document == null || layer == null) return;
    final alpha = value.clamp(0.0, 100.0).toDouble();
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final before = _captureLayerSnapshot(document, clip, frame, layer);
      _ensureLayerVisibleAtFrame(layer, frame);
      document.setLayerAlpha(clip, frame, layer, alpha);
      final after = _captureLayerSnapshot(document, clip, frame, layer);
      _pushEditorHistory(
        tr('sc_changeOpacity'),
        undo: () => _applyLayerSnapshot(document, clip, frame, layer, before),
        redo: () => _applyLayerSnapshot(document, clip, frame, layer, after),
        mergeKey: 'opacity:$clip:$frame:$layer',
      );
      setState(() => _alpha = alpha);
      _renderStage();
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  void _writeTransform(ScTransform transform) {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    final layer = _selectedLayer;
    if (document == null || layer == null) return;
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final before = _captureLayerSnapshot(document, clip, frame, layer);
      _ensureLayerVisibleAtFrame(layer, frame);
      final constrained = _setLayerTransformWithinStage(
        document,
        clip,
        frame,
        layer,
        transform,
      );
      final after = _captureLayerSnapshot(document, clip, frame, layer);
      _pushEditorHistory(
        tr('sc_changeTransform'),
        undo: () => _applyLayerSnapshot(document, clip, frame, layer, before),
        redo: () => _applyLayerSnapshot(document, clip, frame, layer, after),
        mergeKey: 'transform:$clip:$frame:$layer',
      );
      setState(() => _transform = constrained);
      _renderStage();
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _toggleVisibility(int layerIndex) {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    if (document == null) return;
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final before = _captureLayerSnapshot(document, clip, frame, layerIndex);
      final visible = before.visible;
      document.setLayerVisible(clip, frame, layerIndex, !visible);
      final after = _captureLayerSnapshot(document, clip, frame, layerIndex);
      _pushEditorHistory(
        tr('sc_changeVisibility'),
        undo: () =>
            _applyLayerSnapshot(document, clip, frame, layerIndex, before),
        redo: () =>
            _applyLayerSnapshot(document, clip, frame, layerIndex, after),
      );
      unawaited(_refreshLayers());
      unawaited(_renderStage());
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _toggleLayerVisibilityAtFrame(int layerIndex, int frameIndex) {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    if (document == null) return;
    try {
      final clip = _clipIndex;
      final before = _captureLayerSnapshot(
        document,
        clip,
        frameIndex,
        layerIndex,
      );
      final visible = before.visible;
      document.setLayerVisible(clip, frameIndex, layerIndex, !visible);
      final after = _captureLayerSnapshot(
        document,
        clip,
        frameIndex,
        layerIndex,
      );
      _pushEditorHistory(
        tr('sc_changeVisibility'),
        undo: () =>
            _applyLayerSnapshot(document, clip, frameIndex, layerIndex, before),
        redo: () =>
            _applyLayerSnapshot(document, clip, frameIndex, layerIndex, after),
      );
      if (frameIndex == _frameIndex) {
        unawaited(_refreshLayers());
        unawaited(_renderStage());
      } else {
        setState(() {});
      }
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _moveLayer(int layerIndex, int direction) async {
    if (_saving || _rendering || _clipLoading) return;
    final document = _document;
    if (document == null) return;
    try {
      final clip = _clipIndex;
      final newIndex = document.moveLayer(clip, layerIndex, direction);
      if (newIndex >= 0) {
        _pushEditorHistory(
          tr('sc_moveLayer'),
          undo: () {
            document.moveLayer(clip, newIndex, -direction);
          },
          redo: () {
            document.moveLayer(clip, layerIndex, direction);
          },
        );
        _selectedLayer = newIndex;

        await _refreshLayers(keepSelection: true);
        await _renderStage();
      }
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
