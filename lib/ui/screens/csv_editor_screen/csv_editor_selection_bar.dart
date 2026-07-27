import 'package:flutter/material.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';

class CsvEditorSelectionBar extends StatelessWidget {
  final int selectedCellCount;
  final AppTheme theme;
  final AppLanguage language;
  final VoidCallback onClearSelection;
  final VoidCallback onCopy;
  final VoidCallback onClearCells;

  const CsvEditorSelectionBar({
    super.key,
    required this.selectedCellCount,
    required this.theme,
    required this.language,
    required this.onClearSelection,
    required this.onCopy,
    required this.onClearCells,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.close, color: theme.textPrimary),
          onPressed: onClearSelection,
        ),
        const SizedBox(width: 8),
        Text(
          AppStrings.get(
            'csv_selected',
            language,
            args: ['$selectedCellCount'],
          ),
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        IconButton(
          icon: Icon(Icons.copy, color: theme.textSecondary),
          tooltip: AppStrings.get('csv_copy', language),
          onPressed: onCopy,
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, color: theme.textSecondary),
          tooltip: AppStrings.get('csv_clearCells', language),
          onPressed: onClearCells,
        ),
      ],
    );
  }
}
