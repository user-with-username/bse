part of '../sc_editor_screen.dart';

mixin _ScEditorTextFieldActionsMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _createTextField() async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _ScTextPromptDialog(
        theme: widget.theme,
        title: tr('sc_newTextField'),
        hint: tr('sc_name'),
        initialText: tr(
          'sc_defaultTextFieldName',
          args: ['${document.symbolsOfKind(2).length + 1}'],
        ),
        cancelLabel: tr('sc_cancel'),
        confirmLabel: tr('sc_create'),
      ),
    );
    if (name == null ||
        name.trim().isEmpty ||
        !mounted ||
        _document != document ||
        _saving ||
        _rendering ||
        _clipLoading) {
      return;
    }
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final id = document.createTextField(clip, frame, name.trim());
      _invalidateAddPanelSymbols();
      await _refreshLayers(keepSelection: false);
      final index = _layers.indexWhere((layer) => layer.symbolId == id);
      if (index >= 0) {
        _centerLayerOnStage(document, clip, frame, index);
        _selectLayer(index);
        final snapshot = _captureLayerSnapshot(document, clip, frame, index);
        _pushEditorHistory(
          tr('sc_textFieldCreated'),
          undo: () => document.deleteLayer(clip, index),
          redo: () {
            final restored = document.addLayer(clip, frame, id, name.trim());
            if (restored < 0) throw StateError(tr('sc_errorAddSymbol'));
            _applyLayerSnapshot(document, clip, frame, restored, snapshot);
          },
        );
      }
      await _renderStage();
      if (mounted) showEditorSnackBar(tr('sc_textFieldCreated'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _createMovieClipModifier(int type) async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    final names = <int, String>{38: 'Mask', 39: 'Masked', 40: 'Unmasked'};
    final name = names[type];
    if (name == null) return;
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final id = document.createMovieClipModifier(clip, frame, type, name);
      _invalidateAddPanelSymbols();
      await _refreshLayers(keepSelection: false);
      final index = _layers.indexWhere((layer) => layer.symbolId == id);
      if (index >= 0) {
        _selectLayer(index);
        final snapshot = _captureLayerSnapshot(document, clip, frame, index);
        _pushEditorHistory(
          tr('sc_modifierCreated'),
          undo: () => document.deleteLayer(clip, index),
          redo: () {
            final restored = document.addLayer(clip, frame, id, name);
            if (restored < 0) throw StateError(tr('sc_errorAddSymbol'));
            _applyLayerSnapshot(document, clip, frame, restored, snapshot);
          },
        );
      }
      await _renderStage(maxDimension: 2048);
      if (mounted) showEditorSnackBar(tr('sc_modifierCreated'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _updateSelectedTextFieldString(
    int symbolId,
    int which,
    String value,
  ) async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    try {
      final before = document.textFieldInfo(symbolId);
      if (before == null) throw StateError('TextField not found');
      final previous = switch (which) {
        0 => before.text,
        1 => before.fontName,
        2 => before.typographyFile,
        _ => throw ArgumentError.value(which, 'which'),
      };
      if (previous == value) return;
      document.setTextFieldString(symbolId, which, value);
      _pushEditorHistory(
        tr('sc_textFieldUpdated'),
        mergeKey: 'textfield:$symbolId:string:$which',
        undo: () async {
          document.setTextFieldString(symbolId, which, previous);
          await _renderStage(maxDimension: 2048);
        },
        redo: () async {
          document.setTextFieldString(symbolId, which, value);
          await _renderStage(maxDimension: 2048);
        },
      );
      await _renderStage(maxDimension: 2048);
      if (mounted) showEditorSnackBar(tr('sc_textFieldUpdated'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _updateSelectedTextFieldInfo(ScTextFieldInfo value) async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    try {
      final before = document.textFieldInfo(value.id);
      if (before == null) throw StateError('TextField not found');
      document.setTextFieldInfo(value);
      _pushEditorHistory(
        tr('sc_textFieldUpdated'),
        mergeKey: 'textfield:${value.id}:properties',
        undo: () async {
          document.setTextFieldInfo(before);
          await _renderStage(maxDimension: 2048);
        },
        redo: () async {
          document.setTextFieldInfo(value);
          await _renderStage(maxDimension: 2048);
        },
      );
      await _renderStage(maxDimension: 2048);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _updateMovieClipModifierType(int symbolId, int type) {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    final symbol = document.symbolById(symbolId);
    if (symbol == null || symbol.kind != 3 || symbol.modifierType == type)
      return;
    final previous = symbol.modifierType;
    try {
      document.setMovieClipModifierType(symbolId, type);
      _pushEditorHistory(
        tr('sc_modifierTypeChanged'),
        mergeKey: 'modifier:$symbolId:type',
        undo: () async {
          document.setMovieClipModifierType(symbolId, previous);
          await _renderStage(maxDimension: 2048);
        },
        redo: () async {
          document.setMovieClipModifierType(symbolId, type);
          await _renderStage(maxDimension: 2048);
        },
      );
      _invalidateAddPanelSymbols();
      setState(() {});
      unawaited(_renderStage(maxDimension: 2048));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }
}
