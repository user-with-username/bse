import 'package:flutter/material.dart';
import '../../../core/constants/strings.dart';
import '../../canvas/ui_components/ui_components.dart';

class CanvasLayoutResult {
  final List<UiComponent> components;
  final double listTopY;

  CanvasLayoutResult({
    required this.components,
    required this.listTopY,
  });
}

class CanvasLayout {
  static CanvasLayoutResult build({
    required Size size,
    required EdgeInsets padding,
    required AppLanguage language,
    required String? workspacePath,
    required bool isLoading,
  }) {
    final width = size.width - 48;
    final components = <UiComponent>[
      HeaderBarComponent(
        position: Offset(24, padding.top + 16),
        size: Size(width, 32),
        language: language,
      ),
    ];

    double y = padding.top + 72;
    final hasWorkspace = workspacePath != null && workspacePath.isNotEmpty;

    components.add(
      NewProjectButtonComponent(
        position: Offset(24, y),
        size: Size(width, 52),
        language: language,
      ),
    );
    y += 60;

    if (!hasWorkspace) {
      components.add(
        BaseText(
          position: Offset(24, y),
          text: AppStrings.get('noWorkspaceHint', language),
          fontSize: 14,
          fontWeight: FontWeight.normal,
          isSecondary: true,
        ),
      );
      y += 30;
    } else {
      y += 25;
      components.add(
        BaseText(
          position: Offset(29, y),
          text: AppStrings.get('existingProjects', language),
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      );
      y += 32;
    }

    return CanvasLayoutResult(
      components: components,
      listTopY: y,
    );
  }
}