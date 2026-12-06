part of '../sc_editor_screen.dart';

mixin _ScEditorPropertiesPanelMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildPropertiesContent() {
    final layerIndex = _selectedLayer!;
    final transform = _transform;
    final visible = _document!.isLayerVisible(
      _clipIndex,
      _frameIndex,
      layerIndex,
    );
    final selectedSymbol = _document!.symbolById(_layers[layerIndex].symbolId);
    final textField = selectedSymbol?.kind == 2
        ? _document!.textFieldInfo(selectedSymbol!.id)
        : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _layers[layerIndex].name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: visible ? tr('sc_hideLayer') : tr('sc_showLayer'),
              onPressed: () => _toggleVisibility(layerIndex),
              icon: Icon(
                visible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: widget.theme.textSecondary,
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: widget.theme.textSecondary),
              color: widget.theme.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: widget.theme.border),
              ),
              onSelected: (value) {
                switch (value) {
                  case 'rename':
                    _renameLayer(layerIndex);
                    break;
                  case 'replace':
                    _replaceLayerFromLibrary();
                    break;
                  case 'replaceImage':
                    _importImageFromDevice(replaceSelected: true);
                    break;
                  case 'up':
                    unawaited(_moveLayer(layerIndex, -1));
                    break;
                  case 'down':
                    unawaited(_moveLayer(layerIndex, 1));
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'rename',
                  child: Text(
                    tr('sc_rename'),
                    style: TextStyle(color: widget.theme.textPrimary),
                  ),
                ),
                PopupMenuItem(
                  value: 'replace',
                  child: Text(
                    tr('sc_replaceFromLibrary'),
                    style: TextStyle(color: widget.theme.textPrimary),
                  ),
                ),
                PopupMenuItem(
                  value: 'replaceImage',
                  child: Text(
                    tr('sc_importAndReplace'),
                    style: TextStyle(color: widget.theme.textPrimary),
                  ),
                ),
                PopupMenuItem(
                  value: 'up',
                  enabled: layerIndex > 0,
                  child: Text(
                    tr('sc_moveUp'),
                    style: TextStyle(color: widget.theme.textPrimary),
                  ),
                ),
                PopupMenuItem(
                  value: 'down',
                  enabled: layerIndex < _layers.length - 1,
                  child: Text(
                    tr('sc_moveDown'),
                    style: TextStyle(color: widget.theme.textPrimary),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (selectedSymbol?.kind == 1)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: PopupMenuButton<int>(
                tooltip: tr('sc_addMaskModifier'),
                color: widget.theme.surface,
                surfaceTintColor: Colors.transparent,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: widget.theme.border),
                ),
                onSelected: (type) => unawaited(_createMovieClipModifier(type)),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 38,
                    child: Text(
                      tr('sc_maskModifierType'),
                      style: TextStyle(color: widget.theme.textPrimary),
                    ),
                  ),
                  PopupMenuItem(
                    value: 39,
                    child: Text(
                      tr('sc_maskedModifierType'),
                      style: TextStyle(color: widget.theme.textPrimary),
                    ),
                  ),
                  PopupMenuItem(
                    value: 40,
                    child: Text(
                      tr('sc_unmaskedModifierType'),
                      style: TextStyle(color: widget.theme.textPrimary),
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: widget.theme.bg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: widget.theme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.layers_outlined,
                        size: 15,
                        color: widget.theme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tr('sc_addMaskModifier'),
                        style: TextStyle(
                          color: widget.theme.textPrimary,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.expand_more,
                        size: 15,
                        color: widget.theme.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        if (_document!.vectorShapes.containsKey(_layers[layerIndex].symbolId))
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _editSelectedVectorShape,
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: Text(tr('sc_editVectorShape')),
                style: TextButton.styleFrom(
                  foregroundColor: widget.theme.textPrimary,
                ),
              ),
            ),
          ),
        if (!visible)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('sc_layerHiddenOnFrame'),
                    style: TextStyle(
                      color: widget.theme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _toggleVisibility(layerIndex),
                  child: Text(
                    tr('sc_show'),
                    style: TextStyle(color: widget.theme.textPrimary),
                  ),
                ),
              ],
            ),
          )
        else if (transform != null) ...[
          Row(
            children: [
              _numberField('X', transform.x, (v) => _updatePosition(x: v)),
              _numberField('Y', transform.y, (v) => _updatePosition(y: v)),
              _numberField(
                tr('sc_scaleX'),
                transform.scaleX,
                (v) => _updateScaleRotation(scaleX: v),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _numberField(
                tr('sc_scaleY'),
                transform.scaleY,
                (v) => _updateScaleRotation(scaleY: v),
              ),
              _numberField(
                tr('sc_rotation'),
                transform.rotation,
                (v) => _updateScaleRotation(rotation: v),
              ),
              _numberField(tr('sc_alphaPercent'), _alpha, _updateAlpha),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _numberField(tr('sc_shear'), transform.shear, _updateShear),
              const Expanded(child: SizedBox()),
              const Expanded(child: SizedBox()),
            ],
          ),
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              tr('sc_missingTransformMatrix'),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 12),
            ),
          ),
        if (selectedSymbol?.kind == 2 && textField != null) ...[
          const SizedBox(height: 12),
          Divider(color: widget.theme.border),
          _buildTextFieldControls(textField),
        ],
        if (selectedSymbol?.kind == 3) ...[
          const SizedBox(height: 12),
          Divider(color: widget.theme.border),
          _buildModifierControls(selectedSymbol!),
        ],
      ],
    );
  }

  Widget _buildTextFieldControls(ScTextFieldInfo field) {
    InputDecoration decoration(String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: widget.theme.textSecondary, fontSize: 10),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: widget.theme.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: widget.theme.border),
      ),
    );

    void updateFlags(int bit, bool enabled) {
      final flags = enabled
          ? (field.styleFlags | (1 << bit))
          : (field.styleFlags & ~(1 << bit));
      unawaited(
        _updateSelectedTextFieldInfo(field.copyWith(styleFlags: flags)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('sc_textFieldType'),
          style: TextStyle(
            color: widget.theme.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('text-content-${field.id}-${field.text}'),
          initialValue: field.text,
          minLines: 2,
          maxLines: 5,
          style: TextStyle(color: widget.theme.textPrimary, fontSize: 12),
          decoration: decoration(tr('sc_textContent')),
          onFieldSubmitted: (value) =>
              unawaited(_updateSelectedTextFieldString(field.id, 0, value)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Builder(
                builder: (context) {
                  final bundledFont = ScFonts.familyFor(
                    field.fontName,
                    typographyFile: field.typographyFile,
                  );
                  final currentFont =
                      bundledFont ??
                      (field.fontName.trim().isEmpty
                          ? null
                          : field.fontName.trim());
                  final fonts = <String>{
                    ...ScFonts.families,
                    ?currentFont,
                  }.toList(growable: false);
                  return DropdownButtonFormField<String>(
                    key: ValueKey('text-font-${field.id}-${field.fontName}'),
                    initialValue: currentFont,
                    isExpanded: true,
                    dropdownColor: widget.theme.surface,
                    iconEnabledColor: widget.theme.textSecondary,
                    style: TextStyle(
                      color: widget.theme.textPrimary,
                      fontSize: 11,
                    ),
                    decoration: decoration(tr('sc_fontName')),
                    items: [
                      for (final font in fonts)
                        DropdownMenuItem<String>(
                          value: font,
                          child: Text(
                            font,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        unawaited(
                          _updateSelectedTextFieldString(field.id, 1, value),
                        );
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                key: ValueKey(
                  'text-typography-${field.id}-${field.typographyFile}',
                ),
                initialValue: field.typographyFile,
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
                decoration: decoration(tr('sc_typographyFile')),
                onFieldSubmitted: (value) => unawaited(
                  _updateSelectedTextFieldString(field.id, 2, value),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _numberField(
              tr('sc_textBoxX'),
              field.bounds.left,
              (value) => unawaited(
                _updateSelectedTextFieldInfo(
                  field.copyWith(
                    bounds: Rect.fromLTRB(
                      value,
                      field.bounds.top,
                      value + field.bounds.width,
                      field.bounds.bottom,
                    ),
                  ),
                ),
              ),
            ),
            _numberField(
              tr('sc_textBoxY'),
              field.bounds.top,
              (value) => unawaited(
                _updateSelectedTextFieldInfo(
                  field.copyWith(
                    bounds: Rect.fromLTRB(
                      field.bounds.left,
                      value,
                      field.bounds.right,
                      value + field.bounds.height,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _numberField(
              tr('sc_fontSize'),
              field.fontSize.toDouble(),
              (value) => unawaited(
                _updateSelectedTextFieldInfo(
                  field.copyWith(fontSize: value.round().clamp(0, 255).toInt()),
                ),
              ),
            ),
            _numberField(
              'W',
              field.bounds.width,
              (value) => unawaited(
                _updateSelectedTextFieldInfo(
                  field.copyWith(
                    bounds: Rect.fromLTRB(
                      field.bounds.left,
                      field.bounds.top,
                      field.bounds.left + value,
                      field.bounds.bottom,
                    ),
                  ),
                ),
              ),
            ),
            _numberField(
              'H',
              field.bounds.height,
              (value) => unawaited(
                _updateSelectedTextFieldInfo(
                  field.copyWith(
                    bounds: Rect.fromLTRB(
                      field.bounds.left,
                      field.bounds.top,
                      field.bounds.right,
                      field.bounds.top + value,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                key: ValueKey('text-color-${field.id}-${field.fontColor}'),
                initialValue: _textColorHex(field.fontColor),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
                decoration: decoration(tr('sc_fontColor')),
                onFieldSubmitted: (value) {
                  final color = _parseTextColor(value, field.fontColor);
                  if (color == null) {
                    showEditorSnackBar(
                      tr('sc_enterValidNumber'),
                      isError: true,
                    );
                  } else {
                    unawaited(
                      _updateSelectedTextFieldInfo(
                        field.copyWith(fontColor: color),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                key: ValueKey('text-outline-${field.id}-${field.outlineColor}'),
                initialValue: _textColorHex(field.outlineColor),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
                decoration: decoration(tr('sc_outlineColor')),
                onFieldSubmitted: (value) {
                  final color = _parseTextColor(
                    value,
                    field.outlineColor,
                    forceOpaque: true,
                  );
                  if (color == null) {
                    showEditorSnackBar(
                      tr('sc_enterValidNumber'),
                      isError: true,
                    );
                  } else {
                    unawaited(
                      _updateSelectedTextFieldInfo(
                        field.copyWith(
                          outlineColor: color,
                          styleFlags: field.styleFlags | (1 << 1),
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: field.horizontalAlign.clamp(0, 3).toInt(),
                isExpanded: true,
                decoration: decoration(tr('sc_textAlign')),
                dropdownColor: widget.theme.surface,
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Right')),
                  DropdownMenuItem(value: 1, child: Text('Center')),
                  DropdownMenuItem(value: 2, child: Text('Justify')),
                  DropdownMenuItem(value: 3, child: Text('Left')),
                ],
                onChanged: (value) {
                  if (value != null)
                    unawaited(
                      _updateSelectedTextFieldInfo(
                        field.copyWith(horizontalAlign: value),
                      ),
                    );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: field.verticalAlign.clamp(0, 3).toInt(),
                isExpanded: true,
                decoration: decoration(tr('sc_verticalAlign')),
                dropdownColor: widget.theme.surface,
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Right')),
                  DropdownMenuItem(value: 1, child: Text('Center')),
                  DropdownMenuItem(value: 2, child: Text('Justify')),
                  DropdownMenuItem(value: 3, child: Text('Left')),
                ],
                onChanged: (value) {
                  if (value != null)
                    unawaited(
                      _updateSelectedTextFieldInfo(
                        field.copyWith(verticalAlign: value),
                      ),
                    );
                },
              ),
            ),
          ],
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            tr('sc_bold'),
            style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
          ),
          value: field.isBold,
          onChanged: (value) => updateFlags(2, value),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            tr('sc_italic'),
            style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
          ),
          value: field.isItalic,
          onChanged: (value) => updateFlags(3, value),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            tr('sc_multiline'),
            style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
          ),
          value: field.isMultiline,
          onChanged: (value) => updateFlags(4, value),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            tr('sc_deviceFont'),
            style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
          ),
          value: field.useDeviceFont,
          onChanged: (value) => updateFlags(1, value),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(
            tr('sc_autoKern'),
            style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
          ),
          value: field.autoKern,
          onChanged: (value) => updateFlags(6, value),
        ),
        TextFormField(
          key: ValueKey('text-style-flags-${field.id}-${field.styleFlags}'),
          initialValue: field.styleFlags.toString(),
          keyboardType: TextInputType.number,
          style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
          decoration: decoration(tr('sc_textStyleFlags')),
          onFieldSubmitted: (value) {
            final flags = int.tryParse(value);
            if (flags == null || flags < 0 || flags > 255) {
              showEditorSnackBar(tr('sc_enterValidNumber'), isError: true);
            } else {
              unawaited(
                _updateSelectedTextFieldInfo(field.copyWith(styleFlags: flags)),
              );
            }
          },
        ),
        Row(
          children: [
            _numberField(
              tr('sc_bendAngle'),
              field.bendAngle,
              (value) => unawaited(
                _updateSelectedTextFieldInfo(field.copyWith(bendAngle: value)),
              ),
            ),
            _numberField(
              tr('sc_outlineAngle'),
              field.outlineAngle.toDouble(),
              (value) => unawaited(
                _updateSelectedTextFieldInfo(
                  field.copyWith(outlineAngle: value.round()),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Text(
            'Supercell TextField сохраняет только ASCII, переносы строк и табуляцию. Unicode-символы будут удалены форматом. Флаг системного шрифта и обводки в формате SC общий.',
            style: TextStyle(color: widget.theme.textSecondary, fontSize: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildModifierControls(ScSymbolInfo symbol) {
    final type = symbol.modifierType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('sc_movieClipModifierType'),
          style: TextStyle(
            color: widget.theme.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: [38, 39, 40].contains(type) ? type : 38,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr('sc_modifierKind'),
            labelStyle: TextStyle(
              color: widget.theme.textSecondary,
              fontSize: 10,
            ),
            isDense: true,
            border: OutlineInputBorder(
              borderSide: BorderSide(color: widget.theme.border),
            ),
          ),
          dropdownColor: widget.theme.surface,
          style: TextStyle(color: widget.theme.textPrimary, fontSize: 12),
          items: [
            DropdownMenuItem(value: 38, child: Text(tr('sc_maskModifierType'))),
            DropdownMenuItem(
              value: 39,
              child: Text(tr('sc_maskedModifierType')),
            ),
            DropdownMenuItem(
              value: 40,
              child: Text(tr('sc_unmaskedModifierType')),
            ),
          ],
          onChanged: (value) {
            if (value == null || value == type) return;
            _updateMovieClipModifierType(symbol.id, value);
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            tr('sc_maskMarkerHint'),
            style: TextStyle(
              color: widget.theme.textSecondary,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  String _textColorHex(int value) {
    final red = (value & 0xFF).toRadixString(16).padLeft(2, '0');
    final green = ((value >> 8) & 0xFF).toRadixString(16).padLeft(2, '0');
    final blue = ((value >> 16) & 0xFF).toRadixString(16).padLeft(2, '0');
    return '#$red$green$blue'.toUpperCase();
  }

  int? _parseTextColor(String value, int oldValue, {bool forceOpaque = false}) {
    final clean = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(clean)) return null;
    final rgb = int.tryParse(clean, radix: 16);
    if (rgb == null) return null;
    final red = (rgb >> 16) & 0xFF;
    final green = (rgb >> 8) & 0xFF;
    final blue = rgb & 0xFF;
    final alpha = forceOpaque ? 0xFF000000 : (oldValue & 0xFF000000);
    return alpha | red | (green << 8) | (blue << 16);
  }

  @override
  Widget _numberField(
    String label,
    double value,
    ValueChanged<double> onSubmit,
  ) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: widget.theme.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextFormField(
            key: ValueKey(
              '$label-${value.toStringAsFixed(3)}-$_frameIndex-$_selectedLayer',
            ),
            initialValue: value.toStringAsFixed(2),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            textInputAction: TextInputAction.done,
            style: TextStyle(color: widget.theme.textPrimary, fontSize: 12),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 3),
              border: UnderlineInputBorder(
                borderSide: BorderSide(color: widget.theme.border),
              ),
            ),
            onFieldSubmitted: (text) {
              final parsed = double.tryParse(text.replaceAll(',', '.'));
              if (parsed != null && parsed.isFinite && parsed.abs() <= 100000) {
                onSubmit(parsed);
              } else {
                showEditorSnackBar(tr('sc_enterValidNumber'), isError: true);
              }
            },
          ),
        ],
      ),
    ),
  );
}
