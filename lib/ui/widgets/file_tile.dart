import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../features/project/models/file_node.dart';

class FileTile extends StatelessWidget {
  final FileNode node;
  final bool isExpanded;
  final AppTheme theme;
  final VoidCallback onTap;

  const FileTile({
    super.key,
    required this.node,
    required this.isExpanded,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: EdgeInsets.only(
          left: (node.depth * 16.0) + 8.0,
          top: 6.0,
          bottom: 6.0,
          right: 8.0,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: Icon(
                node.isFile
                    ? Icons.insert_drive_file_outlined
                    : (isExpanded ? Icons.folder : Icons.folder_outlined),
                size: 16,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                node.name,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 15,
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
                  size: 16,
                  color: theme.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
