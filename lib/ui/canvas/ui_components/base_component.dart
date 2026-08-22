import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

abstract class UiComponent {
  final Offset position;
  final Size size;

  UiComponent({required this.position, required this.size});

  void render(Canvas canvas, Size parentSize, AppTheme theme);
}
