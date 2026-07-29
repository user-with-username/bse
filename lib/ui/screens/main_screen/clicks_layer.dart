import 'package:flutter/material.dart';
import '../../../core/constants/strings.dart';
import '../../../core/theme/app_theme.dart';

class ClicksLayer extends StatelessWidget {
  final EdgeInsets padding;
  final double width;
  final List<String> projects;
  final bool hasWorkspace;
  final bool isLoading;
  final double listTopY;
  final AppLanguage language;
  final AppTheme theme;
  final VoidCallback onSettingsTap;
  final VoidCallback onNewProjectTap;
  final ValueChanged<String> onProjectTap;

  const ClicksLayer({
    super.key,
    required this.padding,
    required this.width,
    required this.projects,
    required this.hasWorkspace,
    required this.isLoading,
    required this.listTopY,
    required this.language,
    required this.theme,
    required this.onSettingsTap,
    required this.onNewProjectTap,
    required this.onProjectTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = padding.top;
    final newProjectY = topPadding + 72;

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

        if (hasWorkspace)
          Positioned.fill(
            top: listTopY,
            child: isLoading
                ? Center(
                    child: Text(
                      AppStrings.get('loading', language),
                      style: TextStyle(
                        fontSize: 16,
                        fontFamily: 'monospace',
                        color: theme.textSecondary,
                      ),
                    ),
                  )
                : projects.isEmpty
                    ? Center(
                        child: Text(
                          AppStrings.get('noProjectsFound', language),
                          style: TextStyle(
                            fontSize: 16,
                            fontFamily: 'monospace',
                            color: theme.textSecondary,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 24,
                          right: 24,
                          bottom: 24,
                        ),
                        itemCount: projects.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          final project = projects[index];
                          return Container(
                            height: 54,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: theme.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => onProjectTap(project),
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.folder_outlined,
                                        size: 24,
                                        color: theme.textSecondary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          project,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w500,
                                            fontFamily: 'monospace',
                                            color: theme.textPrimary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 24,
                                        color: theme.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
      ],
    );
  }
}
