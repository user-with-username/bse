import 'package:flutter/material.dart';
import '../../../core/constants/strings.dart';
import '../../canvas/ui_components/ui_components.dart';

class CanvasLayoutResult {
  final List<UiComponent> components;
  final double firstProjectY;

  CanvasLayoutResult({
    required this.components,
    required this.firstProjectY,
  });
}

class CanvasLayout {
  static CanvasLayoutResult build({
    required Size size,
    required EdgeInsets padding,
    required AppLanguage language,
    required String? workspacePath,
    required List<String> projects,
    required bool isLoading,
    double scrollOffset = 0.0,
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

    final firstProjectY = y;

    if (isLoading) {
      _addCenterText(components, 'Загрузка...', size);
    } else if (projects.isEmpty && hasWorkspace) {
      _addCenterText(
        components,
        AppStrings.get('noProjectsFound', language),
        size,
      );
    } else {
      for (int i = 0; i < projects.length; i++) {
        final itemY = firstProjectY + (i * 66) - scrollOffset;

        if (itemY + 54 > firstProjectY && itemY < size.height) {
          components.add(
            ProjectTileComponent(
              position: Offset(24, itemY),
              size: Size(width, 54),
              titleText: projects[i],
            ),
          );
        }
      }
    }

    return CanvasLayoutResult(
      components: components,
      firstProjectY: firstProjectY,
    );
  }

  static void _addCenterText(List<UiComponent> list, String text, Size size) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 16, fontFamily: 'monospace'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    list.add(
      BaseText(
        position: Offset(
          (size.width - painter.width) / 2,
          (size.height - painter.height) / 2,
        ),
        text: text,
        fontSize: 16,
        fontWeight: FontWeight.normal,
        isSecondary: true,
      ),
    );
  }
}