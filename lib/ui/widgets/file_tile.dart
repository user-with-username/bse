import 'package:bse/core/models/file_node.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class FileTile extends StatelessWidget {
  final FileNode node;
  final bool isExpanded;
  final AppTheme theme;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const FileTile({
    super.key,
    required this.node,
    required this.isExpanded,
    required this.theme,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.only(
          left: (node.depth * 20.0) + 12.0,
          top: 10.0,
          bottom: 10.0,
          right: 12.0,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Icon(
                node.isFile
                    ? Icons.insert_drive_file_outlined
                    : (isExpanded ? Icons.folder : Icons.folder_outlined),
                size: 24,
                color: node.isFile
                    ? theme.textSecondary
                    : theme.textPrimary.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                node.name,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 17,
                  fontWeight: node.isFile ? FontWeight.normal : FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (node.isDirectory)
              AnimatedRotation(
                turns: isExpanded ? 0.25 : 0.0,
                duration: const Duration(milliseconds: 150),
                child: Icon(
                  Icons.keyboard_arrow_right,
                  size: 20,
                  color: theme.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
