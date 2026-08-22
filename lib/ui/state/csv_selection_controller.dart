import 'dart:math' as math;

import 'package:bse/core/models/cell_position.dart';
import 'package:flutter/services.dart';

class CsvSelectionController {
  CellPosition? start;
  CellPosition? end;
  bool isSelectingArea = false;

  bool get hasSelection => start != null && end != null;

  void begin(CellPosition position) {
    isSelectingArea = true;
    start = position;
    end = position;
  }

  void updateEnd(CellPosition position) {
    end = position;
  }

  void endDrag() {
    isSelectingArea = false;
  }

  void clear() {
    start = null;
    end = null;
  }

  (int minCol, int maxCol)? displayColumnRange(List<int> activeColumnOrder) {
    if (!hasSelection) return null;
    final startCol = activeColumnOrder.indexOf(start!.rawColumnIndex);
    final endCol = activeColumnOrder.indexOf(end!.rawColumnIndex);
    if (startCol == -1 || endCol == -1) return null;
    return (math.min(startCol, endCol), math.max(startCol, endCol));
  }

  (int minRow, int maxRow)? rowRange() {
    if (!hasSelection) return null;
    return (
      math.min(start!.visibleRowIndex, end!.visibleRowIndex),
      math.max(start!.visibleRowIndex, end!.visibleRowIndex),
    );
  }

  int selectedCellCount(List<int> activeColumnOrder) {
    final cols = displayColumnRange(activeColumnOrder);
    final rows = rowRange();
    if (cols == null || rows == null) return 0;
    return (cols.$2 - cols.$1 + 1) * (rows.$2 - rows.$1 + 1);
  }

  Future<void> copyToClipboard(
    List<List<String>> visibleData,
    List<int> activeColumnOrder,
  ) async {
    final cols = displayColumnRange(activeColumnOrder);
    final rows = rowRange();
    if (cols == null || rows == null) return;

    final StringBuffer buffer = StringBuffer();
    for (int r = rows.$1; r <= rows.$2; r++) {
      final List<String> rowLine = [];
      for (int c = cols.$1; c <= cols.$2; c++) {
        final rawCol = activeColumnOrder[c];
        final val = rawCol < visibleData[r].length
            ? visibleData[r][rawCol]
            : '';
        rowLine.add(val.replaceAll('\n', ' '));
      }
      buffer.writeln(rowLine.join('\t'));
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString()));
  }

  void clearSelectedCells(
    List<List<String>> rawData,
    List<int> visibleToRawIndexMap,
    List<int> activeColumnOrder,
  ) {
    final cols = displayColumnRange(activeColumnOrder);
    final rows = rowRange();
    if (cols == null || rows == null) return;

    for (int r = rows.$1; r <= rows.$2; r++) {
      final rawRow = visibleToRawIndexMap[r];
      for (int c = cols.$1; c <= cols.$2; c++) {
        final rawCol = activeColumnOrder[c];
        while (rawData[rawRow].length <= rawCol) {
          rawData[rawRow].add('');
        }
        rawData[rawRow][rawCol] = '';
      }
    }
  }
}
