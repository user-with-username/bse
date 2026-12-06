import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings.dart';

abstract class BaseEditor extends StatefulWidget {
  final String fileName;
  final String filePath;
  final AppTheme theme;
  final AppLanguage language;

  const BaseEditor({
    super.key,
    required this.fileName,
    required this.filePath,
    required this.theme,
    required this.language,
  });
}

class EditIntent<T> {
  final T target;
  final Object? value;

  const EditIntent(this.target, this.value);
}

abstract class BaseEditorState<E extends BaseEditor> extends State<E> {
  bool isLoading = true;
  String? errorMessage;

  Future<void> open();

  void edit(EditIntent intent);

  Future<void> save();

  @override
  void initState() {
    super.initState();
    open();
  }

  void showEditorSnackBar(
    String message, {
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted || message.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.info_outline_rounded,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          duration: Duration(seconds: isError ? 4 : 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: widget.theme.surface,
          elevation: 3,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: widget.theme.border),
          ),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: widget.theme.textPrimary,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }

  String tr(String key, {List<String>? args}) =>
      AppStrings.get(key, widget.language, args: args ?? const []);
}
