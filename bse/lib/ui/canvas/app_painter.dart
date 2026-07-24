import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'ui_components/ui_components.dart';

class AppPainter extends CustomPainter {
  final AppTheme theme;
  final List<UiComponent> components;

  AppPainter({
    required this.theme,
    required this.components,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.bg);

    for (final component in components) {
      component.render(canvas, size, theme);
    }
  }

  @override
  bool shouldRepaint(covariant AppPainter oldDelegate) {
    return oldDelegate.theme != theme || oldDelegate.components != components;
  }
}