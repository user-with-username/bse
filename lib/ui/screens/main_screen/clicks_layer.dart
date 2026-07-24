import 'package:flutter/material.dart';

class ClicksLayer extends StatelessWidget {
  final EdgeInsets padding;
  final double width;
  final List<String> projects;
  final bool hasWorkspace;
  final VoidCallback onSettingsTap;
  final VoidCallback onNewProjectTap;
  final ValueChanged<String> onProjectTap;

  const ClicksLayer({
    super.key,
    required this.padding,
    required this.width,
    required this.projects,
    required this.hasWorkspace,
    required this.onSettingsTap,
    required this.onNewProjectTap,
    required this.onProjectTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = padding.top;

    // y = topPadding + 72, height = 52
    final newProjectY = topPadding + 72;

    // y += 60 → topPadding + 132
    final yAfterNewProject = topPadding + 72 + 60; // = topPadding + 132

    final firstProjectY = hasWorkspace
        ? yAfterNewProject + 25 + 32
        : yAfterNewProject;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: topPadding + 8,
          right: 16,
          width: 48,
          height: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onSettingsTap,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
          ),
        ),

        Positioned(
          top: newProjectY,
          left: 24,
          width: width,
          height: 52,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: onNewProjectTap,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
          ),
        ),

        if (projects.isNotEmpty && hasWorkspace)
          ...List.generate(projects.length, (i) {
            final y = firstProjectY + (i * 66);
            return Positioned(
              top: y,
              left: 24,
              width: width,
              height: 54,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onProjectTap(projects[i]),
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                ),
              ),
            );
          }),
      ],
    );
  }
}
