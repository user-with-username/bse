import 'package:flutter/material.dart';

import '../../../core/constants/strings.dart';
import '../../../core/theme/app_theme.dart';
import 'base_component.dart';
import 'base_text.dart';

class NewProjectButtonComponent extends UiComponent {
  final AppLanguage language;

  NewProjectButtonComponent({
    required super.position,
    required super.size,
    required this.language,
  });

  @override
  void render(Canvas canvas, Size parentSize, AppTheme theme) {
    final rect = RRect.fromRectAndRadius(
      position & size,
      const Radius.circular(26),
    );

    canvas.drawRRect(
      rect,
      Paint()
        ..color = theme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final text = AppStrings.get('newProject', language);
    BaseText(
      position: Offset(
        position.dx + (size.width / 2) - (text.length * 4.5),
        position.dy + 17,
      ),
      text: text,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.5,
    ).render(canvas, parentSize, theme);
  }
}
