part of '../sc_editor_screen.dart';

Future<ScSaveOptions?> _showScEditorSaveOptionsDialog({
  required BuildContext context,
  required AppTheme theme,
  required AppLanguage language,
  required String fileName,
  required ScFlashDocument document,
}) {
  return showDialog<ScSaveOptions>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _ScEditorSaveOptionsDialog(
      theme: theme,
      language: language,
      fileName: fileName,
      document: document,
    ),
  );
}

class _ScEditorSaveOptionsDialog extends StatefulWidget {
  final AppTheme theme;
  final AppLanguage language;
  final String fileName;
  final ScFlashDocument document;

  const _ScEditorSaveOptionsDialog({
    required this.theme,
    required this.language,
    required this.fileName,
    required this.document,
  });

  @override
  State<_ScEditorSaveOptionsDialog> createState() =>
      _ScEditorSaveOptionsDialogState();
}

class _ScEditorSaveOptionsDialogState
    extends State<_ScEditorSaveOptionsDialog> {
  late ScSaveOptions _options;
  bool _advancedExpanded = false;

  String _tr(String key) => AppStrings.get(key, widget.language);

  @override
  void initState() {
    super.initState();
    _options = widget.document.defaultSaveOptions;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final textStyle = TextStyle(color: theme.textPrimary, fontSize: 13);
    final subtitleStyle = TextStyle(
      color: theme.textSecondary,
      fontSize: 11,
      height: 1.35,
    );
    final fieldDecoration = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: theme.bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: theme.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: theme.border),
      ),
    );

    return Dialog(
      backgroundColor: theme.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 620),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _tr('sc_saveOptionsTitle'),
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: theme.textPrimary),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    splashRadius: 20,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: subtitleStyle,
              ),
              Divider(height: 20, color: theme.border),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 17,
                      color: theme.textSecondary,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _tr('sc_saveDefaultTitle'),
                            style: textStyle.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.document.isSc2
                                ? _tr('sc_saveFormatSc2')
                                : _tr('sc_saveFormatSc1'),
                            style: subtitleStyle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: const ValueKey('sc-editor-save-advanced'),
                  initiallyExpanded: _advancedExpanded,
                  onExpansionChanged: (value) =>
                      setState(() => _advancedExpanded = value),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  iconColor: theme.textPrimary,
                  collapsedIconColor: theme.textSecondary,
                  title: Text(
                    _tr('sc_saveAdvancedOptions'),
                    style: textStyle.copyWith(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _tr('sc_saveAdvancedHint'),
                    style: subtitleStyle,
                  ),
                  children: [
                    if (widget.document.isSc2) ...[
                      _buildFieldLabel(_tr('sc_saveSc2Version'), theme),
                      DropdownButtonFormField<int>(
                        initialValue: _options.sc2Version,
                        decoration: fieldDecoration,
                        dropdownColor: theme.surface,
                        style: textStyle,
                        items: [
                          DropdownMenuItem(
                            value: 5,
                            child: Text('SC2 v5', style: textStyle),
                          ),
                          DropdownMenuItem(
                            value: 6,
                            child: Text(
                              'SC2 v6 · ${_tr('sc_saveExperimental')}',
                              style: textStyle,
                            ),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () => _options = _options.copyWith(sc2Version: value),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildSwitch(
                        _tr('sc_saveHalfPrecision'),
                        _tr('sc_saveHalfPrecisionHint'),
                        _options.sc2HalfPrecisionMatrices,
                        (value) => _options = _options.copyWith(
                          sc2HalfPrecisionMatrices: value,
                        ),
                        theme,
                      ),
                      _buildSwitch(
                        _tr('sc_saveShortFrames'),
                        _tr('sc_saveShortFramesHint'),
                        _options.sc2ShortFrames,
                        (value) =>
                            _options = _options.copyWith(sc2ShortFrames: value),
                        theme,
                      ),
                    ] else ...[
                      _buildFieldLabel(_tr('sc_saveCompression'), theme),
                      DropdownButtonFormField<ScSaveCompression>(
                        initialValue: _options.compression,
                        decoration: fieldDecoration,
                        dropdownColor: theme.surface,
                        style: textStyle,
                        items: [
                          DropdownMenuItem(
                            value: ScSaveCompression.zstandard,
                            child: Text('Zstandard', style: textStyle),
                          ),
                          DropdownMenuItem(
                            value: ScSaveCompression.lzma,
                            child: Text('LZMA', style: textStyle),
                          ),
                          DropdownMenuItem(
                            value: ScSaveCompression.lzham,
                            child: Text('LZHAM', style: textStyle),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () =>
                              _options = _options.copyWith(compression: value),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildSwitch(
                        _tr('sc_saveHighPrecisionMatrices'),
                        _tr('sc_saveHighPrecisionMatricesHint'),
                        _options.sc1HighPrecisionMatrices,
                        (value) => _options = _options.copyWith(
                          sc1HighPrecisionMatrices: value,
                        ),
                        theme,
                      ),
                      if (widget.document.hasLowResTextures)
                        _buildSwitch(
                          _tr('sc_saveLowResTextures'),
                          _tr('sc_saveLowResTexturesHint'),
                          _options.sc1IncludeLowResTextures,
                          (value) => _options = _options.copyWith(
                            sc1IncludeLowResTextures: value,
                          ),
                          theme,
                        ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      _tr('sc_saveFormatCannotConvert'),
                      style: subtitleStyle,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.textPrimary,
                        side: BorderSide(color: theme.border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(_tr('sc_cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.textPrimary,
                        foregroundColor: theme.surface,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.of(context).pop(_options),
                      child: Text(_tr('sc_saveFile')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, AppTheme theme) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 4),
    child: Text(
      label,
      style: TextStyle(
        color: theme.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildSwitch(
    String title,
    String hint,
    bool value,
    ValueChanged<bool> update,
    AppTheme theme,
  ) => SwitchListTile.adaptive(
    dense: true,
    contentPadding: EdgeInsets.zero,
    activeThumbColor: theme.textPrimary,
    activeTrackColor: theme.textPrimary.withValues(alpha: 0.45),
    title: Text(
      title,
      style: TextStyle(
        color: theme.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    ),
    subtitle: Text(
      hint,
      style: TextStyle(color: theme.textSecondary, fontSize: 10, height: 1.25),
    ),
    value: value,
    onChanged: (next) => setState(() => update(next)),
  );
}
