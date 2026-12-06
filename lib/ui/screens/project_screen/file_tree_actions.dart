import 'package:flutter/material.dart';

import '../../../core/constants/strings.dart';
import '../../../core/theme/app_theme.dart';

enum FileTreeAction {
  importFiles,
  createFile,
  createFolder,
  replaceFile,
  delete,
}

Future<FileTreeAction?> showFileTreeActionsSheet({
  required BuildContext context,
  required AppTheme theme,
  required AppLanguage language,
  required bool isFile,
  String? title,
}) {
  return showModalBottomSheet<FileTreeAction>(
    context: context,
    useSafeArea: true,
    backgroundColor: theme.surface,
    sheetAnimationStyle: AnimationStyle.noAnimation,
    builder: (sheetContext) {
      final actions =
          <({
            FileTreeAction action,
            IconData icon,
            String label,
            bool destructive,
          })>[
            if (isFile)
              (
                action: FileTreeAction.replaceFile,
                icon: Icons.swap_horiz_rounded,
                label: AppStrings.get('treeReplaceFile', language),
                destructive: false,
              ),
            (
              action: FileTreeAction.createFile,
              icon: Icons.note_add_outlined,
              label: AppStrings.get('treeCreateFile', language),
              destructive: false,
            ),
            (
              action: FileTreeAction.createFolder,
              icon: Icons.create_new_folder_outlined,
              label: AppStrings.get('treeCreateFolder', language),
              destructive: false,
            ),
            (
              action: FileTreeAction.importFiles,
              icon: Icons.file_upload_outlined,
              label: AppStrings.get('treeImportFiles', language),
              destructive: false,
            ),
            if (title != null)
              (
                action: FileTreeAction.delete,
                icon: Icons.delete_outline_rounded,
                label: AppStrings.get('treeDelete', language),
                destructive: true,
              ),
          ];

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 4,
              decoration: BoxDecoration(
                color: theme.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  title ?? AppStrings.get('treeMenu', language),
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final item in actions)
              InkWell(
                onTap: () => Navigator.of(sheetContext).pop(item.action),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.icon,
                        size: 22,
                        color: item.destructive
                            ? Colors.red
                            : theme.textSecondary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            color: item.destructive
                                ? Colors.red
                                : theme.textPrimary,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: item.destructive
                            ? Colors.red.withValues(alpha: 0.7)
                            : theme.textSecondary.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

Future<bool> confirmFileTreeDelete({
  required BuildContext context,
  required AppTheme theme,
  required AppLanguage language,
  required String name,
  required bool isDirectory,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: theme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.border),
      ),
      title: Text(
        AppStrings.get('treeDeleteTitle', language),
        style: TextStyle(
          color: theme.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: Text(
        AppStrings.get(
          isDirectory ? 'treeDeleteFolderMessage' : 'treeDeleteFileMessage',
          language,
          args: [name],
        ),
        style: TextStyle(
          color: theme.textSecondary,
          fontSize: 13,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: theme.textSecondary),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(AppStrings.get('sc_cancel', language)),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(AppStrings.get('treeDelete', language)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

Future<String?> showFileTreeNameDialog({
  required BuildContext context,
  required AppTheme theme,
  required AppLanguage language,
  required String title,
  required String hint,
  required String confirmLabel,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _FileTreeNameDialog(
      theme: theme,
      language: language,
      title: title,
      hint: hint,
      confirmLabel: confirmLabel,
    ),
  );
}

class _FileTreeNameDialog extends StatefulWidget {
  final AppTheme theme;
  final AppLanguage language;
  final String title;
  final String hint;
  final String confirmLabel;

  const _FileTreeNameDialog({
    required this.theme,
    required this.language,
    required this.title,
    required this.hint,
    required this.confirmLabel,
  });

  @override
  State<_FileTreeNameDialog> createState() => _FileTreeNameDialogState();
}

class _FileTreeNameDialogState extends State<_FileTreeNameDialog> {
  final _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    final invalid =
        value.isEmpty ||
        value == '.' ||
        value == '..' ||
        value.contains('/') ||
        value.contains('\\');
    if (invalid) {
      setState(() {
        _errorText = AppStrings.get('treeInvalidName', widget.language);
      });
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.theme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: widget.theme.border),
      ),
      title: Text(
        widget.title,
        style: TextStyle(
          color: widget.theme.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 255,
        textInputAction: TextInputAction.done,
        style: TextStyle(color: widget.theme.textPrimary),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: TextStyle(color: widget.theme.textSecondary),
          errorText: _errorText,
          counterStyle: TextStyle(color: widget.theme.textSecondary),
          filled: true,
          fillColor: widget.theme.bg,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 11,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: widget.theme.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: widget.theme.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: widget.theme.textSecondary),
          ),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: widget.theme.textSecondary,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppStrings.get('sc_cancel', widget.language)),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: widget.theme.textPrimary,
          ),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
