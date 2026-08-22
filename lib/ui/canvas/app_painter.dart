import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'ui_components/ui_components.dart';

class AppPainter extends CustomPainter {
  final AppTheme theme;
  final List<UiComponent> components;
  final double firstProjectY;

  AppPainter({
    required this.theme,
    required this.components,
    this.firstProjectY = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.bg);

    for (final component in components) {
      if (component is ProjectTileComponent && firstProjectY > 0) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(0, firstProjectY, size.width, size.height),
        );
        component.render(canvas, size, theme);
        canvas.restore();
      } else {
        component.render(canvas, size, theme);
      }
    }
  }

  @override
  bool shouldRepaint(covariant AppPainter oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.components != components ||
        oldDelegate.firstProjectY != firstProjectY;
  }
}
