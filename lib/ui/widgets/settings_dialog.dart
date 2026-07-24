import 'package:flutter/material.dart';
import '../../core/constants/strings.dart';
import '../../core/storage/workspace_manager.dart';
import '../../core/theme/app_theme.dart';

class SettingsDialog extends StatelessWidget {
  final AppTheme theme;
  final AppLanguage language;
  final double contentWidth;
  final VoidCallback onClose;
  final Function(TapDownDetails) onThemeToggle;
  final VoidCallback onLanguageToggle;
  final VoidCallback onWorkspaceChanged;

  const SettingsDialog({
    super.key,
    required this.theme,
    required this.language,
    required this.contentWidth,
    required this.onClose,
    required this.onThemeToggle,
    required this.onLanguageToggle,
    required this.onWorkspaceChanged,
  });

  @override
  Widget build(BuildContext context) {
    final currentPath = WorkspaceManager.workspacePath;

    return GestureDetector(
      onTap: onClose,
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: Colors.black54,
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: contentWidth > 380 ? 380 : contentWidth,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.get('settingsTitle', language),
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: onClose,
                        icon: Icon(
                          Icons.close_rounded,
                          color: theme.textPrimary,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  ListTile(
                    leading: Icon(
                      Icons.palette_outlined,
                      color: theme.textSecondary,
                    ),
                    title: Text(
                      AppStrings.get('themeLabel', language),
                      style: TextStyle(color: theme.textPrimary),
                    ),
                    trailing: GestureDetector(
                      onTapDown: onThemeToggle,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.border, width: 1.5),
                          borderRadius: BorderRadius.circular(20),
                          color: theme.surface,
                        ),
                        child: Text(
                          theme == AppTheme.dark
                              ? AppStrings.get('themeDark', language)
                              : AppStrings.get('themeLight', language),
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),

                  ListTile(
                    leading: Icon(
                      Icons.language_rounded,
                      color: theme.textSecondary,
                    ),
                    title: Text(
                      AppStrings.get('languageLabel', language),
                      style: TextStyle(color: theme.textPrimary),
                    ),
                    trailing: GestureDetector(
                      onTap: onLanguageToggle,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.border, width: 1.5),
                          borderRadius: BorderRadius.circular(20),
                          color: theme.surface,
                        ),
                        child: Text(
                          language == AppLanguage.ru
                              ? AppStrings.get('languageRu', language)
                              : AppStrings.get('languageEn', language),
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),

                  ListTile(
                    leading: Icon(
                      Icons.folder_open_rounded,
                      color: theme.textSecondary,
                    ),
                    title: Text(
                      AppStrings.get('workspaceLabel', language),
                      style: TextStyle(color: theme.textPrimary),
                    ),
                    subtitle: Text(
                      currentPath ?? AppStrings.get('defaultPath', language),
                      style: TextStyle(
                        color: theme.textSecondary,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: GestureDetector(
                      onTap: () async {
                        await WorkspaceManager.pickAndSaveWorkspace();
                        onWorkspaceChanged();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.border, width: 1.5),
                          borderRadius: BorderRadius.circular(20),
                          color: theme.surface,
                        ),
                        child: Text(
                          AppStrings.get('change', language),
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
