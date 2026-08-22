import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'base_component.dart';

class BaseIconComponent extends UiComponent {
  final IconData icon;
  final double iconSize;
  final bool isSecondary;

  BaseIconComponent({
    required super.position,
    required this.icon,
    this.iconSize = 24.0,
    this.isSecondary = true,
  }) : super(size: Size(iconSize, iconSize));

  @override
  void render(Canvas canvas, Size parentSize, AppTheme theme) {
    final color = isSecondary ? theme.textSecondary : theme.textPrimary;

    final textPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: iconSize,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(canvas, position);
  }
}
