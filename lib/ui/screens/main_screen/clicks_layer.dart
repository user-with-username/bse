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
    return Stack(
      children: [
        Positioned(
          top: padding.top + 8,
          right: 16,
          width: 48,
          height: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onSettingsTap,
            ),
          ),
        ),
        Positioned(
          top: padding.top + 72,
          left: 24,
          width: width,
          height: 52,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: onNewProjectTap,
            ),
          ),
        ),
        if (projects.isNotEmpty && hasWorkspace)
          ...List.generate(projects.length, (i) {
            final y = padding.top + 172 + (i * 66);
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
                ),
              ),
            );
          }),
      ],
    );
  }
}
