import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'base_component.dart';

abstract class BaseContainer extends UiComponent {
  final double borderRadius;
  final List<UiComponent> children;

  BaseContainer({
    required super.position,
    required super.size,
    this.borderRadius = 12.0,
    this.children = const [],
  });

  @override
  void render(Canvas canvas, Size parentSize, AppTheme theme) {
    final rect = RRect.fromRectAndRadius(
      position & size,
      Radius.circular(borderRadius),
    );
    canvas.drawRRect(rect, Paint()..color = theme.surface);

    for (final child in children) {
      child.render(canvas, size, theme);
    }
  }
}
