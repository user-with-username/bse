import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final AppTheme theme;
  final String label;
  final bool isLoading;
  final TextInputAction textInputAction;
  final String? errorText;
  final int maxLines;
  final VoidCallback? onSubmitted;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.theme,
    required this.label,
    required this.isLoading,
    required this.textInputAction,
    this.errorText,
    this.maxLines = 1,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        style: TextStyle(color: theme.textPrimary),
        textInputAction: textInputAction,
        maxLines: maxLines,
        minLines: 1,
        onSubmitted: (_) => onSubmitted?.call(),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: theme.textSecondary),
          errorText: errorText,
          enabled: !isLoading,
          border: _buildBorder(theme.border),
          enabledBorder: _buildBorder(theme.border),
          focusedBorder: _buildBorder(theme.textPrimary, width: 2),
          errorBorder: _buildBorder(Colors.red, width: 2),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          filled: true,
          fillColor: theme.surface,
        ),
      ),
    );
  }

  OutlineInputBorder _buildBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
