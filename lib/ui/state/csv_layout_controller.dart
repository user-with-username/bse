import 'dart:math' as math;

import 'csv_collapse_controller.dart';
import 'csv_column_controller.dart';

class CsvLayoutController {
  final double minColumnWidth;
  final double maxColumnWidth;
  final double baseRowHeight;
  final double arrayItemHeight;

  CsvLayoutController({
    this.minColumnWidth = 100.0,
    this.maxColumnWidth = 380.0,
    this.baseRowHeight = 44.0,
    this.arrayItemHeight = 24.0,
  });

  List<List<String>> visibleData = [];
  final List<int> visibleToRawIndexMap = [];

  final List<double> columnWidths = [];
  final List<double> columnPositions = [];
  final List<double> rowHeights = [];
  final List<double> rowPositions = [];

  void recompute({
    required List<List<String>> rawData,
    required CsvColumnController columns,
    required CsvCollapseController collapse,
  }) {
    if (rawData.isEmpty) return;

    final filtered = _filterByCollapseState(rawData, collapse);
    visibleData = filtered;

    columns.ensureInitialized(_maxRowLength(filtered));

    final activeColumnOrder = columns.activeColumnOrder;
    _computeColumnGeometry(filtered, activeColumnOrder);
    _computeRowGeometry(filtered, activeColumnOrder);
  }

  List<List<String>> _filterByCollapseState(
    List<List<String>> rawData,
    CsvCollapseController collapse,
  ) {
    final List<List<String>> filtered = [];
    visibleToRawIndexMap.clear();

    filtered.add(rawData[0]);
    visibleToRawIndexMap.add(0);

    if (rawData.length > 1) {
      filtered.add(rawData[1]);
      visibleToRawIndexMap.add(1);
    }

    bool isCurrentParentCollapsed = false;
    for (int r = 2; r < rawData.length; r++) {
      final row = rawData[r];
      final bool hasName = row.isNotEmpty && row[0].trim().isNotEmpty;

      if (hasName) {
        isCurrentParentCollapsed = collapse.isCollapsed(r);
        filtered.add(row);
        visibleToRawIndexMap.add(r);
      } else if (!isCurrentParentCollapsed) {
        filtered.add(row);
        visibleToRawIndexMap.add(r);
      }
    }
    return filtered;
  }

  int _maxRowLength(List<List<String>> rows) {
    int maxLen = 0;
    for (final row in rows) {
      if (row.length > maxLen) maxLen = row.length;
    }
    return maxLen;
  }

  void _computeColumnGeometry(
    List<List<String>> filtered,
    List<int> activeColumnOrder,
  ) {
    columnWidths.clear();
    columnPositions.clear();

    double currentX = 0.0;
    final sampleSize = math.min(filtered.length, 100);

    for (final rawColIdx in activeColumnOrder) {
      double maxCellWidth = minColumnWidth;

      for (int r = 0; r < sampleSize; r++) {
        if (rawColIdx >= filtered[r].length) continue;
        final cellText = filtered[r][rawColIdx];
        if (cellText.isEmpty) continue;

        if (cellText.startsWith('ARRAY:')) {
          for (final item in cellText.substring(6).split('|')) {
            final double estimatedWidth = item.length * 8.0 + 32.0;
            if (estimatedWidth > maxCellWidth) maxCellWidth = estimatedWidth;
          }
        } else {
          final isHeader = r == 0;
          final isTypeRow = r == 1;
          final extraIndent = (rawColIdx == 0 && !isHeader && !isTypeRow)
              ? 32.0
              : 24.0;
          final double estimatedWidth = cellText.length * 8.5 + extraIndent;
          if (estimatedWidth > maxCellWidth) maxCellWidth = estimatedWidth;
        }
      }

      final double finalColWidth = maxCellWidth.clamp(
        minColumnWidth,
        maxColumnWidth,
      );
      columnWidths.add(finalColWidth);
      columnPositions.add(currentX);
      currentX += finalColWidth;
    }
  }

  void _computeRowGeometry(
    List<List<String>> filtered,
    List<int> activeColumnOrder,
  ) {
    rowHeights.clear();
    rowPositions.clear();
    double currentY = 0.0;

    for (int r = 0; r < filtered.length; r++) {
      rowPositions.add(currentY);

      if (r == 0 || r == 1) {
        rowHeights.add(baseRowHeight);
        currentY += baseRowHeight;
        continue;
      }

      final double rowHeight = _computeRowHeight(
        filtered[r],
        activeColumnOrder,
      );
      rowHeights.add(rowHeight);
      currentY += rowHeight;
    }
  }

  double _computeRowHeight(List<String> row, List<int> activeColumnOrder) {
    double maxCellContentHeight = baseRowHeight;

    for (
      int displayIdx = 0;
      displayIdx < activeColumnOrder.length;
      displayIdx++
    ) {
      final rawColIdx = activeColumnOrder[displayIdx];
      if (rawColIdx >= row.length) continue;

      final cellText = row[rawColIdx];
      if (cellText.isEmpty) continue;

      final double availableColWidth = columnWidths[displayIdx];

      if (cellText.startsWith('ARRAY:')) {
        final count = cellText.substring(6).split('|').length;
        final double arrayHeight = (count * arrayItemHeight) + 16.0;
        if (arrayHeight > maxCellContentHeight) {
          maxCellContentHeight = arrayHeight;
        }
      } else {
        final extraIndent = (displayIdx == 0 && rawColIdx == 0) ? 32.0 : 24.0;
        final double maxTextWidth = math.max(
          10.0,
          availableColWidth - extraIndent,
        );

        final int charCapacity = (maxTextWidth / 7.5).floor();
        if (charCapacity > 0 && cellText.length > charCapacity) {
          final int estimatedLines = (cellText.length / charCapacity).ceil();
          final double calculatedCellHeight = (estimatedLines * 16.0) + 20.0;
          if (calculatedCellHeight > maxCellContentHeight) {
            maxCellContentHeight = calculatedCellHeight;
          }
        }
      }
    }
    return maxCellContentHeight;
  }
}
