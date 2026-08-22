import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import 'row_diff_view.dart';

void showCsvRowDiffSheet({
  required BuildContext context,
  required int clickedRowIndex,
  required List<List<String>> visibleData,
  required List<int> activeColumnOrder,
  required List<String> headers,
  required AppTheme theme,
  required AppLanguage language,
}) {
  if (clickedRowIndex < 0 || clickedRowIndex >= visibleData.length) return;

  int compareRowIndex = clickedRowIndex > 2
      ? clickedRowIndex - 1
      : (clickedRowIndex + 1 < visibleData.length
            ? clickedRowIndex + 1
            : clickedRowIndex);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final currentRow = visibleData[clickedRowIndex];
          final compareRow = visibleData[compareRowIndex];

          final oldBuffer = StringBuffer();
          final newBuffer = StringBuffer();

          for (final colIdx in activeColumnOrder) {
            final colName =
                colIdx < headers.length && headers[colIdx].isNotEmpty
                ? headers[colIdx]
                : AppStrings.get(
                    'csv_column',
                    language,
                    args: ['${colIdx + 1}'],
                  );

            final valOld = colIdx < compareRow.length ? compareRow[colIdx] : '';
            final valNew = colIdx < currentRow.length ? currentRow[colIdx] : '';

            oldBuffer.writeln('$colName: $valOld');
            newBuffer.writeln('$colName: $valNew');
          }

          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.85,
            child: Column(
              children: [
                _DiffSheetHeader(
                  theme: theme,
                  language: language,
                  clickedRowIndex: clickedRowIndex,
                  compareRowIndex: compareRowIndex,
                  visibleData: visibleData,
                  onCompareRowSelected: (selectedIdx) {
                    setModalState(() {
                      compareRowIndex = selectedIdx;
                    });
                  },
                ),
                Expanded(
                  child: RowDiffViewWidget(
                    oldText: oldBuffer.toString(),
                    newText: newBuffer.toString(),
                    theme: theme,
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _DiffSheetHeader extends StatelessWidget {
  final AppTheme theme;
  final AppLanguage language;
  final int clickedRowIndex;
  final int compareRowIndex;
  final List<List<String>> visibleData;
  final ValueChanged<int> onCompareRowSelected;

  const _DiffSheetHeader({
    required this.theme,
    required this.language,
    required this.clickedRowIndex,
    required this.compareRowIndex,
    required this.visibleData,
    required this.onCompareRowSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: theme.bg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.get(
                  'csv_rowDiffTitle',
                  language,
                  args: ['${clickedRowIndex + 1}'],
                ),
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.get(
                  'csv_rowDiffCompare',
                  language,
                  args: ['${compareRowIndex + 1}'],
                ),
                style: TextStyle(color: theme.textSecondary, fontSize: 11),
              ),
            ],
          ),
          PopupMenuButton<int>(
            icon: Icon(Icons.swap_vert, color: theme.textSecondary),
            tooltip: AppStrings.get('csv_rowDiffChoose', language),
            onSelected: onCompareRowSelected,
            itemBuilder: (context) {
              return List.generate(math.min(50, visibleData.length), (i) {
                return PopupMenuItem(
                  value: i,
                  child: Text(
                    AppStrings.get(
                      'csv_row',
                      language,
                      args: ['${i + 1} (${visibleData[i].first})'],
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              });
            },
          ),
        ],
      ),
    );
  }
}
