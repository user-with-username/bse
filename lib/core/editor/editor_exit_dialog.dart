import 'package:flutter/material.dart';

import '../constants/strings.dart';
import '../theme/app_theme.dart';

enum EditorExitChoice { save, discard, cancel }

Future<EditorExitChoice> showEditorExitDialog({
  required BuildContext context,
  required AppTheme theme,
  required AppLanguage language,
}) async {
  final choice = await showDialog<EditorExitChoice>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: theme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.border),
      ),
      title: Text(
        AppStrings.get('editor_unsavedTitle', language),
        style: TextStyle(
          color: theme.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: Text(
        AppStrings.get('editor_unsavedMessage', language),
        style: TextStyle(color: theme.textSecondary, fontSize: 13, height: 1.4),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: theme.textSecondary),
          onPressed: () =>
              Navigator.of(dialogContext).pop(EditorExitChoice.cancel),
          child: Text(AppStrings.get('sc_cancel', language)),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: theme.textSecondary),
          onPressed: () =>
              Navigator.of(dialogContext).pop(EditorExitChoice.discard),
          child: Text(AppStrings.get('editor_discard', language)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: theme.textPrimary,
            foregroundColor: theme.bg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () =>
              Navigator.of(dialogContext).pop(EditorExitChoice.save),
          child: Text(AppStrings.get('sc_save', language)),
        ),
      ],
    ),
  );
  return choice ?? EditorExitChoice.cancel;
}
