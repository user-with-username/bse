import 'package:flutter/material.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../state/csv_column_controller.dart';

void showCsvColumnSettingsSheet({
  required BuildContext context,
  required CsvColumnController columns,
  required List<String> headers,
  required AppTheme theme,
  required AppLanguage language,
  required VoidCallback onChanged,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.get('csv_columnSettings', language),
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setModalState(columns.showAll);
                        onChanged();
                      },
                      child: Text(
                        AppStrings.get('csv_showAll', language),
                        style: TextStyle(color: theme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white10, height: 1),
              Expanded(
                child: ReorderableListView.builder(
                  itemCount: columns.columnOrder.length,
                  onReorderItem: (oldIndex, newIndex) {
                    setModalState(() => columns.reorder(oldIndex, newIndex));
                    onChanged();
                  },
                  itemBuilder: (context, index) {
                    final rawColIdx = columns.columnOrder[index];
                    final isHidden = columns.hiddenColumns.contains(rawColIdx);
                    final title =
                        (rawColIdx < headers.length &&
                            headers[rawColIdx].isNotEmpty)
                        ? headers[rawColIdx]
                        : AppStrings.get(
                            'csv_column',
                            language,
                            args: ['${rawColIdx + 1}'],
                          );

                    return ListTile(
                      key: ValueKey('col_$rawColIdx'),
                      leading: Checkbox(
                        value: !isHidden,
                        activeColor: theme.textPrimary,
                        checkColor: theme.bg,
                        onChanged: (val) {
                          setModalState(
                            () => columns.toggleVisibility(
                              rawColIdx,
                              val == true,
                            ),
                          );
                          onChanged();
                        },
                      ),
                      title: Text(
                        title,
                        style: TextStyle(
                          color: isHidden
                              ? theme.textSecondary
                              : theme.textPrimary,
                          decoration: isHidden
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      trailing: Icon(
                        Icons.drag_handle,
                        color: theme.textSecondary,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}
