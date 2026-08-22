import 'package:flutter/material.dart';

import '../../../core/constants/strings.dart';
import '../../../core/theme/app_theme.dart';
import 'base_component.dart';
import 'base_icon.dart';
import 'base_text.dart';

class HeaderBarComponent extends UiComponent {
  final AppLanguage language;

  HeaderBarComponent({
    required super.position,
    required super.size,
    required this.language,
  });

  @override
  void render(Canvas canvas, Size parentSize, AppTheme theme) {
    BaseText(
      position: Offset(position.dx, position.dy + 2),
      text: AppStrings.get('appTitle', language),
      fontSize: 20,
      fontWeight: FontWeight.w300,
      letterSpacing: 0.5,
    ).render(canvas, parentSize, theme);

    BaseIconComponent(
      position: Offset(position.dx + size.width - 28, position.dy),
      icon: Icons.settings_rounded,
      iconSize: 28,
      isSecondary: false,
    ).render(canvas, parentSize, theme);
  }
}
