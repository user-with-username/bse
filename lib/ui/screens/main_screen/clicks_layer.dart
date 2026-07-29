import 'package:flutter/material.dart';

class ClicksLayer extends StatelessWidget {
  final EdgeInsets padding;
  final double width;
  final List<String> projects;
  final bool hasWorkspace;
  final VoidCallback onSettingsTap;
  final VoidCallback onNewProjectTap;
  final ValueChanged<String> onProjectTap;
  final ScrollController scrollController;

  const ClicksLayer({
    super.key,
    required this.padding,
    required this.width,
    required this.projects,
    required this.hasWorkspace,
    required this.onSettingsTap,
    required this.onNewProjectTap,
    required this.onProjectTap,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = padding.top;
    final newProjectY = topPadding + 72;
    final yAfterNewProject = topPadding + 72 + 60;

    final firstProjectY = hasWorkspace
        ? yAfterNewProject + 25 + 32
        : yAfterNewProject;

    final screenHeight = MediaQuery.of(context).size.height;
    final maxListHeight = screenHeight - firstProjectY - 20;

    return Stack(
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
          Positioned(
            top: firstProjectY,
            left: 24,
            width: width,
            height: maxListHeight > 0 ? maxListHeight : 0,
            child: SingleChildScrollView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Column(
                children: List.generate(projects.length, (i) {
                  return Container(
                    height: 54,
                    margin: const EdgeInsets.only(bottom: 12),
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
              ),
            ),
          ),
      ],
    );
  }
}
