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

  void showEditorSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final Widget content = isError
        ? Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 13)),
              ),
            ],
          )
        : Text(message, style: const TextStyle(fontSize: 13));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: content,
        duration: Duration(seconds: isError ? 4 : 2),
        backgroundColor: widget.theme.surface,
        behavior: isError ? SnackBarBehavior.floating : null,
        shape: isError
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: Colors.red.withValues(alpha: 0.3),
                  width: 1,
                ),
              )
            : null,
      ),
    );
  }

  String tr(String key, {List<String>? args}) =>
      AppStrings.get(key, widget.language, args: args!);
}
