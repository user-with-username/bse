import 'package:flutter/material.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';

class ProjectScreenAppBar extends StatelessWidget {
  final String projectName;
  final String subtitle;
  final AppTheme theme;
  final AppLanguage language;
  final VoidCallback? onClose;
  final VoidCallback? onMenuPressed;

  final bool isSearching;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback onSearchToggle;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClose;

  const ProjectScreenAppBar({
    super.key,
    required this.projectName,
    required this.subtitle,
    required this.theme,
    required this.language,
    this.onClose,
    this.onMenuPressed,
    this.isSearching = false,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchToggle,
    required this.onSearchChanged,
    required this.onSearchClose,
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
            if (!isSearching) ...[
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
              if (onMenuPressed != null)
                IconButton(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 28,
                    color: theme.textPrimary,
                  ),
                  tooltip: AppStrings.get('treeMenu', language),
                  onPressed: onMenuPressed,
                  splashRadius: 20,
                  padding: const EdgeInsets.all(8),
                ),
              IconButton(
                icon: Icon(
                  Icons.search_rounded,
                  size: 28,
                  color: theme.textPrimary,
                ),
                tooltip: AppStrings.get('search', language),
                onPressed: onSearchToggle,
                splashRadius: 20,
                padding: const EdgeInsets.all(8),
              ),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 32,
                  color: theme.textPrimary,
                ),
                tooltip: AppStrings.get('closeProject', language),
                onPressed: onClose ?? () => Navigator.of(context).maybePop(),
                splashRadius: 20,
                padding: const EdgeInsets.all(8),
              ),
            ] else ...[
              Expanded(
                child: TextField(
                  controller: searchController,
                  focusNode: searchFocusNode,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: theme.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: AppStrings.get('search', language),
                    hintStyle: TextStyle(
                      color: theme.textSecondary.withValues(alpha: 0.6),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: onSearchChanged,
                ),
              ),
              GestureDetector(
                onTap: onSearchClose,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Icon(
                    Icons.close_rounded,
                    size: 32,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (!isSearching) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(color: theme.textSecondary, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}
