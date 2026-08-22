import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class CsvCellEditOverlay extends StatelessWidget {
  final double x;
  final double y;
  final double width;
  final double height;
  final double leftPadding;
  final TextEditingController controller;
  final FocusNode focusNode;
  final AppTheme theme;
  final VoidCallback onSubmitted;

  const CsvCellEditOverlay({
    super.key,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.leftPadding,
    required this.controller,
    required this.focusNode,
    required this.theme,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x,
      top: y,
      width: width,
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: Border.all(color: theme.border, width: 1.0),
        ),
        padding: EdgeInsets.only(
          left: leftPadding,
          right: 8.0,
          top: 4.0,
          bottom: 4.0,
        ),
        alignment: Alignment.centerLeft,
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          maxLines: null,
          cursorColor: theme.textSecondary,
          cursorWidth: 1.5,
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 13,
            fontFamily: 'monospace',
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
          onSubmitted: (_) => onSubmitted(),
        ),
      ),
    );
  }
}
