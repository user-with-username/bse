part of '../sc_editor_screen.dart';

mixin _ScEditorVectorShapeActionsMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _editSelectedVectorShape() async {
    if (_saving || _rendering || _clipLoading || _shapeProcessing) return;
    final document = _document;
    final layerIndex = _selectedLayer;
    if (document == null ||
        layerIndex == null ||
        layerIndex < 0 ||
        layerIndex >= _layers.length)
      return;
    final activeDocument = document;
    if (_playing) _stopPlayback();
    final symbolId = _layers[layerIndex].symbolId;
    final initial = document.vectorShapes[symbolId];
    if (initial == null) return;
    final edited = await showDialog<ScVectorShapeData>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ScVectorShapeEditorDialog(
        theme: widget.theme,
        initialShape: initial,
        title: tr('sc_editVectorShape'),
        nameLabel: tr('sc_name'),
        cancelLabel: tr('sc_cancel'),
        clearLabel: tr('sc_clearDrawing'),
        createLabel: tr('sc_save'),
        penLabel: tr('sc_vectorPenMode'),
        nodeLabel: tr('sc_vectorNodeMode'),
        closePathLabel: tr('sc_vectorClosePath'),
        openPathLabel: tr('sc_vectorOpenPath'),
        deleteNodeLabel: tr('sc_vectorDeleteNode'),
        makeCurveLabel: tr('sc_vectorMakeCurve'),
        makeCornerLabel: tr('sc_vectorMakeCorner'),
        fillLabel: tr('sc_vectorFill'),
        hint: tr('sc_vectorShapeHint'),
        invalidHint: tr('sc_vectorShapeInvalid'),
      ),
    );
    if (edited == null || !mounted || _document != activeDocument) return;
    if (_rendering) {
      showEditorSnackBar(tr('sc_editorBusy'));
      return;
    }
    try {
      final clip = _clipIndex;
      final previousLayerName = _layers[layerIndex].name;
      final nextLayerName = edited.name.trim().isEmpty
          ? previousLayerName
          : edited.name.trim();
      setState(() {
        _shapeProcessing = true;
        _shapeProcessingMessage = tr('sc_processingShape');
      });
      await activeDocument.updateVectorShapeAsync(symbolId, edited);
      activeDocument.renameLayer(clip, layerIndex, nextLayerName);
      _externalTextureArtifactsDirty = true;
      _pushEditorHistory(
        tr('sc_vectorShapeUpdated'),
        undo: () async {
          if (mounted) {
            setState(() {
              _shapeProcessing = true;
              _shapeProcessingMessage = tr('sc_processingShape');
            });
          }
          try {
            await activeDocument.updateVectorShapeAsync(symbolId, initial);
            activeDocument.renameLayer(clip, layerIndex, previousLayerName);
          } finally {
            if (mounted)
              setState(() {
                _shapeProcessing = false;
                _shapeProcessingMessage = null;
              });
          }
        },
        redo: () async {
          if (mounted) {
            setState(() {
              _shapeProcessing = true;
              _shapeProcessingMessage = tr('sc_processingShape');
            });
          }
          try {
            await activeDocument.updateVectorShapeAsync(symbolId, edited);
            activeDocument.renameLayer(clip, layerIndex, nextLayerName);
          } finally {
            if (mounted)
              setState(() {
                _shapeProcessing = false;
                _shapeProcessingMessage = null;
              });
          }
        },
      );
      await _refreshLayers();
      await _renderStage();
      if (mounted) showEditorSnackBar(tr('sc_vectorShapeUpdated'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    } finally {
      if (mounted)
        setState(() {
          _shapeProcessing = false;
          _shapeProcessingMessage = null;
        });
    }
  }
}
