import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'base_component.dart';

class BaseText extends UiComponent {
  final String text;
  final double fontSize;
  final FontWeight fontWeight;
  final bool isSecondary;
  final double letterSpacing;
  final Color? color;

  BaseText({
    required super.position,
    required this.text,
    this.fontSize = 15.0,
    this.fontWeight = FontWeight.normal,
    this.isSecondary = false,
    this.letterSpacing = 0.0,
    this.color,
  }) : super(size: Size.zero);

  @override
  void render(Canvas canvas, Size parentSize, AppTheme theme) {
    final textColor =
        color ?? (isSecondary ? theme.textSecondary : theme.textPrimary);

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          color: textColor,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(canvas, position);
  }
}
