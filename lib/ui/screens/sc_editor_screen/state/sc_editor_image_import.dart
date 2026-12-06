part of '../sc_editor_screen.dart';

mixin _ScEditorImageImportMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _importImageFromDevice({bool replaceSelected = false}) async {
    final document = _document;
    final layerIndex = _selectedLayer;
    if (document == null ||
        _saving ||
        _rendering ||
        _clipLoading ||
        _shapeProcessing)
      return;
    if (replaceSelected &&
        (layerIndex == null ||
            layerIndex < 0 ||
            layerIndex >= _layers.length)) {
      showEditorSnackBar(tr('sc_selectObjectHint'));
      return;
    }
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;

      if (_saving ||
          _rendering ||
          _clipLoading ||
          _shapeProcessing ||
          _document != document)
        return;
      final file = result.files.single;
      final bytes =
          file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null || bytes.isEmpty)
        throw StateError(tr('sc_readImageFailed'));
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      ui.ImageDescriptor? descriptor;
      ui.Codec? codec;
      ui.Image? decodedImage;
      try {
        descriptor = await ui.ImageDescriptor.encoded(buffer);

        const maxImageDimension = 4096;
        const maxImagePixels = 16000000.0;
        final sourceMax = math.max(descriptor.width, descriptor.height);
        final edgeScale = maxImageDimension / sourceMax;
        final pixelCount = descriptor.width * descriptor.height;
        final pixelScale = pixelCount > maxImagePixels
            ? math.sqrt(maxImagePixels / pixelCount)
            : 1.0;
        final scale = math.min(1.0, math.min(edgeScale, pixelScale));
        final targetWidth = math.max(1, (descriptor.width * scale).round());
        final targetHeight = math.max(1, (descriptor.height * scale).round());
        codec = await descriptor.instantiateCodec(
          targetWidth: scale < 1.0 ? targetWidth : null,
          targetHeight: scale < 1.0 ? targetHeight : null,
        );
        final frame = await codec.getNextFrame();
        final image = frame.image;
        decodedImage = image;
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) throw StateError(tr('sc_decodeImageFailed'));
        final name = file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
        final rgba = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        int? importedSymbolId;
        final clip = _clipIndex;
        final frameIndex = _frameIndex;
        final importName = name.isEmpty ? tr('sc_importedImageName') : name;
        if (_saving ||
            _rendering ||
            _clipLoading ||
            _shapeProcessing ||
            _document != document)
          return;
        if (_playing) _stopPlayback();
        setState(() {
          _shapeProcessing = true;
          _shapeProcessingMessage = tr('sc_compressingImage');
        });
        try {
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || _document != document) return;

          final previousSymbolId = replaceSelected
              ? _layers[layerIndex!].symbolId
              : null;
          importedSymbolId = await document.importBitmapAsync(
            clip,
            frameIndex,
            rgba,
            image.width,
            image.height,
            importName,
            replaceLayerIndex: replaceSelected ? layerIndex : null,
          );

          if (!mounted || _document != document) return;
          _externalTextureArtifactsDirty = true;
          _invalidateAddPanelSymbols();
          await _refreshLayers(keepSelection: replaceSelected);
          final newLayer = replaceSelected
              ? (layerIndex ?? -1)
              : _layers.indexWhere(
                  (layer) => layer.symbolId == importedSymbolId,
                );
          final resolvedImportedSymbolId = importedSymbolId;
          if (newLayer >= 0) {
            final changedLayer = newLayer;
            if (!replaceSelected) {
              _centerLayerOnStage(document, clip, frameIndex, changedLayer);
            }
            final addedLayerSnapshot = replaceSelected
                ? null
                : _captureLayerSnapshot(
                    document,
                    clip,
                    frameIndex,
                    changedLayer,
                  );
            if (replaceSelected && previousSymbolId != null) {
              _pushEditorHistory(
                tr('sc_replaceLayerSymbolHistory'),
                undo: () => document.replaceLayerSymbol(
                  clip,
                  changedLayer,
                  previousSymbolId,
                ),
                redo: () => document.replaceLayerSymbol(
                  clip,
                  changedLayer,
                  resolvedImportedSymbolId,
                ),
              );
            } else {
              _pushEditorHistory(
                tr('sc_imageAdded'),
                undo: () => document.deleteLayer(clip, changedLayer),
                redo: () {
                  final restored = document.addLayer(
                    clip,
                    frameIndex,
                    resolvedImportedSymbolId,
                    importName,
                  );
                  if (restored < 0) throw StateError(tr('sc_errorAddSymbol'));
                  final snapshot = addedLayerSnapshot;
                  if (snapshot != null) {
                    _applyLayerSnapshot(
                      document,
                      clip,
                      frameIndex,
                      restored,
                      snapshot,
                    );
                  }
                },
              );
            }
          }
          if (newLayer >= 0) _selectLayer(newLayer);
          await _renderStage();
          if (mounted) {
            showEditorSnackBar(
              replaceSelected
                  ? tr('sc_layerSymbolReplaced', args: [importName])
                  : tr('sc_imageAdded'),
              actionLabel: replaceSelected ? tr('sc_undoNow') : null,
              onAction: replaceSelected ? _undoEditor : null,
            );
          }
        } finally {
          if (mounted)
            setState(() {
              _shapeProcessing = false;
              _shapeProcessingMessage = null;
            });
        }
      } finally {
        decodedImage?.dispose();
        codec?.dispose();
        descriptor?.dispose();
        buffer.dispose();
      }
    } catch (e) {
      if (mounted)
        showEditorSnackBar(
          '${tr('sc_importFailed')}: ${_localizedError(e)}',
          isError: true,
        );
    }
  }

  @override
  Future<void> _createMovieClip() async {
    if (_document == null || _saving || _rendering || _clipLoading) return;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _ScTextPromptDialog(
        theme: widget.theme,
        title: tr('sc_newMovieClip'),
        hint: tr('sc_name'),
        initialText: tr(
          'sc_defaultMovieClipName',
          args: ['${(_document?.libraryMovieClips.length ?? 0) + 1}'],
        ),
        cancelLabel: tr('sc_cancel'),
        confirmLabel: tr('sc_create'),
      ),
    );
    if (name == null ||
        name.isEmpty ||
        !mounted ||
        _document == null ||
        _saving ||
        _rendering ||
        _clipLoading) {
      return;
    }
    try {
      final index = _document!.createMovieClip(name);
      _invalidateAddPanelSymbols();
      unawaited(_activateClip(index));
      showEditorSnackBar(tr('sc_movieClipCreated'));
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
