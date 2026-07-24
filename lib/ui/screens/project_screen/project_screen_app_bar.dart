import 'package:flutter/material.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';

class ProjectScreenAppBar extends StatelessWidget {
  final String projectName;
  final String subtitle;
  final AppTheme theme;
  final AppLanguage language;
  final VoidCallback? onClose;

  const ProjectScreenAppBar({
    super.key,
    required this.projectName,
    required this.subtitle,
    required this.theme,
    required this.language,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                projectName,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: theme.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.close_rounded,
                size: 32,
                color: theme.textPrimary,
              ),
              tooltip: AppStrings.get('closeProject', language),
              onPressed: onClose ?? () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: 14,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}