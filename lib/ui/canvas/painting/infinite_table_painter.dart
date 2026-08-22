import 'dart:math' as math;

import 'package:bse/core/models/cell_position.dart';
import 'package:bse/ui/state/csv_search_controller.dart';
import 'package:bse/ui/state/position_index.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings.dart';
import 'highlighted_text_builder.dart';

class InfiniteTablePainter extends CustomPainter {
  final List<List<String>> csvData;
  final List<int> columnOrder;
  final List<double> columnWidths;
  final List<double> columnPositions;
  final List<double> rowHeights;
  final List<double> rowPositions;
  final Matrix4 matrix;
  final Map<String, TextPainter> textCache;
  final double viewportWidth;
  final double viewportHeight;
  final double arrayItemHeight;

  final List<int> visibleToRawIndexMap;
  final Set<int> parentRowIndices;
  final Map<int, bool> collapsedRows;
  final CsvSearchController searchController;

  final int? draggingDisplayColIndex;
  final double? dragCanvasX;

  final int? editingVisibleRowIndex;
  final int? editingRawColumnIndex;

  final CellPosition? selectionStart;
  final CellPosition? selectionEnd;

  final AppTheme theme;
  final AppLanguage language;

  InfiniteTablePainter({
    required this.csvData,
    required this.columnOrder,
    required this.columnWidths,
    required this.columnPositions,
    required this.rowHeights,
    required this.rowPositions,
    required this.matrix,
    required this.textCache,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.arrayItemHeight,
    required this.visibleToRawIndexMap,
    required this.parentRowIndices,
    required this.collapsedRows,
    required this.searchController,
    this.draggingDisplayColIndex,
    this.dragCanvasX,
    this.editingVisibleRowIndex,
    this.editingRawColumnIndex,
    this.selectionStart,
    this.selectionEnd,
    required this.theme,
    required this.language,
  });

  TextSpan _highlighted(String text, bool isFocused, TextStyle baseStyle) {
    return HighlightedTextBuilder.build(
      fullText: text,
      query: searchController.currentQuery,
      isFocused: isFocused,
      baseStyle: baseStyle,
      focusedHighlightColor: theme.textPrimary.withValues(alpha: 0.4),
      unfocusedHighlightColor: theme.textPrimary.withValues(alpha: 0.15),
      focusedTextColor: theme.bg,
      unfocusedTextColor: theme.textPrimary,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (csvData.isEmpty ||
        rowPositions.isEmpty ||
        columnPositions.isEmpty ||
        columnOrder.isEmpty) {
      return;
    }

    final double scale = matrix.getMaxScaleOnAxis();
    final double visibleLeft = math.max(0.0, -matrix.storage[12] / scale);
    final double visibleTop = math.max(0.0, -matrix.storage[13] / scale);

    final double currentVisibleWidth = viewportWidth / scale;
    final double currentVisibleHeight = viewportHeight / scale;

    int startRow = math.max(
      0,
      PositionIndex.locate(rowPositions, visibleTop) - 2,
    );
    int endRow = startRow;
    while (endRow < csvData.length - 1 &&
        rowPositions[endRow] < visibleTop + currentVisibleHeight) {
      endRow++;
    }
    endRow = math.min(csvData.length - 1, endRow + 2);

    int startCol = math.max(
      0,
      PositionIndex.locate(columnPositions, visibleLeft) - 1,
    );
    int endCol = startCol;
    while (endCol < columnPositions.length - 1 &&
        columnPositions[endCol] < visibleLeft + currentVisibleWidth) {
      endCol++;
    }
    endCol = math.min(columnPositions.length - 1, endCol + 1);

    final paints = _TablePaints(theme);

    final selection = _resolveSelectionRange();

    for (int r = startRow; r <= endRow; r++) {
      if (r >= csvData.length) continue;
      _paintRow(
        canvas: canvas,
        rowData: csvData[r],
        rowIndex: r,
        startCol: startCol,
        endCol: endCol,
        paints: paints,
        selection: selection,
      );
    }

    if (selection != null) {
      _paintSelectionOutline(canvas, selection);
    }

    if (draggingDisplayColIndex != null &&
        dragCanvasX != null &&
        draggingDisplayColIndex! < columnOrder.length) {
      _paintFloatingDraggedColumn(canvas, startRow, endRow);
    }
  }

  _SelectionRange? _resolveSelectionRange() {
    if (selectionStart == null || selectionEnd == null) return null;

    final int startDisplayCol = columnOrder.indexOf(
      selectionStart!.rawColumnIndex,
    );
    final int endDisplayCol = columnOrder.indexOf(selectionEnd!.rawColumnIndex);
    if (startDisplayCol == -1 || endDisplayCol == -1) return null;

    return _SelectionRange(
      minCol: math.min(startDisplayCol, endDisplayCol),
      maxCol: math.max(startDisplayCol, endDisplayCol),
      minRow: math.min(
        selectionStart!.visibleRowIndex,
        selectionEnd!.visibleRowIndex,
      ),
      maxRow: math.max(
        selectionStart!.visibleRowIndex,
        selectionEnd!.visibleRowIndex,
      ),
    );
  }

  void _paintRow({
    required Canvas canvas,
    required List<String> rowData,
    required int rowIndex,
    required int startCol,
    required int endCol,
    required _TablePaints paints,
    required _SelectionRange? selection,
  }) {
    final r = rowIndex;
    final double y = rowPositions[r];
    final double currentHeight = rowHeights[r];

    final bool isHeader = r == 0;
    final bool isTypeRow = r == 1;
    final int originalRawIdx = visibleToRawIndexMap[r];

    bool isRowFocused = false;
    if (searchController.hasResults && searchController.currentIndex != -1) {
      isRowFocused =
          searchController
              .results[searchController.currentIndex]
              .visibleRowIndex ==
          r;
    }

    for (
      int displayColIdx = startCol;
      displayColIdx <= endCol;
      displayColIdx++
    ) {
      if (displayColIdx >= columnPositions.length) continue;

      final double x = columnPositions[displayColIdx];
      final double currentColumnWidth = columnWidths[displayColIdx];
      final rect = Rect.fromLTWH(x, y, currentColumnWidth, currentHeight);

      if (displayColIdx == draggingDisplayColIndex) {
        canvas.drawRect(rect, paints.placeholderBg);
        _drawCellBorder(
          canvas,
          x,
          y,
          currentColumnWidth,
          currentHeight,
          paints.border,
        );
        continue;
      }

      final int rawColIdx = columnOrder[displayColIdx];

      if (r == editingVisibleRowIndex && rawColIdx == editingRawColumnIndex) {
        canvas.drawRect(rect, Paint()..color = theme.surface);
        _drawCellBorder(
          canvas,
          x,
          y,
          currentColumnWidth,
          currentHeight,
          paints.border,
        );
        continue;
      }

      final bool isSelectedCell =
          selection != null &&
          !isHeader &&
          !isTypeRow &&
          r >= selection.minRow &&
          r <= selection.maxRow &&
          displayColIdx >= selection.minCol &&
          displayColIdx <= selection.maxCol;

      if (isHeader) {
        canvas.drawRect(rect, paints.headerBg);
      } else if (isTypeRow) {
        canvas.drawRect(rect, paints.typeRowBg);
      } else if (isSelectedCell) {
        canvas.drawRect(rect, paints.selectionBg);
      } else if (isRowFocused) {
        canvas.drawRect(rect, paints.focusedRowBg);
      }

      _drawCellBorder(
        canvas,
        x,
        y,
        currentColumnWidth,
        currentHeight,
        paints.border,
      );

      final bool isCollapseToggleCell =
          displayColIdx == 0 &&
          rawColIdx == 0 &&
          !isHeader &&
          !isTypeRow &&
          parentRowIndices.contains(originalRawIdx);
      if (isCollapseToggleCell) {
        _paintCollapseArrow(
          canvas,
          x,
          y,
          currentHeight,
          collapsedRows[originalRawIdx] ?? false,
          paints.arrow,
        );
      }

      final String rawCellText = rawColIdx < rowData.length
          ? rowData[rawColIdx]
          : '';
      if (rawCellText.isEmpty) continue;

      bool isCurrentCellFocused = false;
      if (isRowFocused &&
          searchController.results[searchController.currentIndex].columnIndex ==
              rawColIdx) {
        isCurrentCellFocused = true;
      }

      if (rawCellText.startsWith('ARRAY:')) {
        _paintArrayCell(
          canvas,
          rawCellText,
          x,
          y,
          currentColumnWidth,
          isCurrentCellFocused,
          paints,
        );
      } else {
        _paintTextCell(
          canvas: canvas,
          text: rawCellText,
          x: x,
          y: y,
          currentColumnWidth: currentColumnWidth,
          currentHeight: currentHeight,
          isHeader: isHeader,
          isTypeRow: isTypeRow,
          displayColIdx: displayColIdx,
          rawColIdx: rawColIdx,
          originalRawIdx: originalRawIdx,
          isCurrentCellFocused: isCurrentCellFocused,
        );
      }
    }
  }

  void _drawCellBorder(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    Paint border,
  ) {
    canvas.drawLine(
      Offset(x, y + height),
      Offset(x + width, y + height),
      border,
    );
    canvas.drawLine(
      Offset(x + width, y),
      Offset(x + width, y + height),
      border,
    );
  }

  void _paintCollapseArrow(
    Canvas canvas,
    double x,
    double y,
    double currentHeight,
    bool isCollapsed,
    Paint arrowPaint,
  ) {
    final path = Path();
    final double arrowCenterX = x + 16.0;
    final double arrowCenterY = y + (currentHeight / 2);

    if (isCollapsed) {
      path.moveTo(arrowCenterX - 3, arrowCenterY - 5);
      path.lineTo(arrowCenterX + 4, arrowCenterY);
      path.lineTo(arrowCenterX - 3, arrowCenterY + 5);
    } else {
      path.moveTo(arrowCenterX - 5, arrowCenterY - 3);
      path.lineTo(arrowCenterX, arrowCenterY + 4);
      path.lineTo(arrowCenterX + 5, arrowCenterY - 3);
    }
    path.close();
    canvas.drawPath(path, arrowPaint);
  }

  void _paintArrayCell(
    Canvas canvas,
    String rawCellText,
    double x,
    double y,
    double currentColumnWidth,
    bool isCurrentCellFocused,
    _TablePaints paints,
  ) {
    final List<String> subItems = rawCellText.substring(6).split('|');

    for (int idx = 0; idx < subItems.length; idx++) {
      final String itemText = subItems[idx];
      final double itemY = y + 8.0 + (idx * arrayItemHeight);

      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x + 8.0,
          itemY,
          currentColumnWidth - 16.0,
          arrayItemHeight - 4.0,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(badgeRect, paints.badgeBg);

      final String cacheKey =
          "${itemText}_sub_${searchController.currentQuery}_${isCurrentCellFocused}_$idx";
      TextPainter? textPainter = textCache[cacheKey];

      if (textPainter == null) {
        final baseStyle = TextStyle(
          color: theme.textPrimary,
          fontSize: 12,
          fontFamily: 'monospace',
        );
        textPainter = TextPainter(
          text: TextSpan(
            text: "${idx + 1}. ",
            style: baseStyle,
            children: [_highlighted(itemText, isCurrentCellFocused, baseStyle)],
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '...',
        );
        textPainter.layout();
        textCache[cacheKey] = textPainter;
      }
      textPainter.paint(
        canvas,
        Offset(
          x + 14.0,
          itemY + (arrayItemHeight - 4.0 - textPainter.height) / 2,
        ),
      );
    }
  }

  void _paintTextCell({
    required Canvas canvas,
    required String text,
    required double x,
    required double y,
    required double currentColumnWidth,
    required double currentHeight,
    required bool isHeader,
    required bool isTypeRow,
    required int displayColIdx,
    required int rawColIdx,
    required int originalRawIdx,
    required bool isCurrentCellFocused,
  }) {
    final textXOffset =
        (displayColIdx == 0 &&
            rawColIdx == 0 &&
            !isHeader &&
            !isTypeRow &&
            parentRowIndices.contains(originalRawIdx))
        ? 32.0
        : 12.0;
    final double maxTextWidth = math.max(
      10.0,
      currentColumnWidth - textXOffset - 12.0,
    );

    final String cacheKey =
        "${text}_${isHeader}_${isTypeRow}_${searchController.currentQuery}_${isCurrentCellFocused}_$maxTextWidth";
    TextPainter? textPainter = textCache[cacheKey];

    if (textPainter == null) {
      final baseStyle = TextStyle(
        color: isHeader
            ? theme.textPrimary
            : (isTypeRow ? theme.textSecondary : theme.textPrimary),
        fontWeight: (isHeader || isTypeRow)
            ? FontWeight.bold
            : FontWeight.normal,
        fontSize: isTypeRow ? 11 : 13,
        fontFamily: 'monospace',
      );
      textPainter = TextPainter(
        text: _highlighted(text, isCurrentCellFocused, baseStyle),
        textDirection: TextDirection.ltr,
        maxLines: null,
      );
      textPainter.layout(maxWidth: maxTextWidth);
      textCache[cacheKey] = textPainter;
    }

    final double yOffset = (currentHeight - textPainter.height) / 2;
    textPainter.paint(canvas, Offset(x + textXOffset, y + yOffset));
  }

  void _paintSelectionOutline(Canvas canvas, _SelectionRange selection) {
    final double areaLeft = columnPositions[selection.minCol];
    final double areaTop = rowPositions[selection.minRow];
    final double areaRight =
        columnPositions[selection.maxCol] + columnWidths[selection.maxCol];
    final double areaBottom =
        rowPositions[selection.maxRow] + rowHeights[selection.maxRow];

    final areaBorderPaint = Paint()
      ..color = theme.textPrimary.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawRect(
      Rect.fromLTRB(areaLeft, areaTop, areaRight, areaBottom),
      areaBorderPaint,
    );
  }

  void _paintFloatingDraggedColumn(Canvas canvas, int startRow, int endRow) {
    final int rawColIdx = columnOrder[draggingDisplayColIndex!];
    final double currentColumnWidth = columnWidths[draggingDisplayColIndex!];
    final double x = dragCanvasX! - (currentColumnWidth / 2);

    final double startY = rowPositions[startRow];
    final double totalDraggedHeight =
        (rowPositions[endRow] + rowHeights[endRow]) - startY;

    final floatRect = Rect.fromLTWH(
      x,
      startY,
      currentColumnWidth,
      totalDraggedHeight,
    );
    final floatRRect = RRect.fromRectAndRadius(
      floatRect,
      const Radius.circular(8),
    );

    canvas.drawShadow(Path()..addRRect(floatRRect), Colors.black, 8.0, true);
    canvas.drawRRect(floatRRect, Paint()..color = theme.surface);
    canvas.drawRRect(
      floatRRect,
      Paint()
        ..color = theme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    for (int r = startRow; r <= endRow; r++) {
      if (r >= csvData.length) continue;
      final List<String> rowData = csvData[r];
      final double y = rowPositions[r];
      final double currentHeight = rowHeights[r];

      final String rawCellText = rawColIdx < rowData.length
          ? rowData[rawColIdx]
          : '';
      if (rawCellText.isEmpty || rawCellText.startsWith('ARRAY:')) continue;

      final isHeader = r == 0;
      final isTypeRow = r == 1;

      final baseStyle = TextStyle(
        color: isHeader
            ? theme.textPrimary
            : (isTypeRow ? theme.textSecondary : theme.textPrimary),
        fontWeight: (isHeader || isTypeRow)
            ? FontWeight.bold
            : FontWeight.normal,
        fontSize: isTypeRow ? 11 : 13,
        fontFamily: 'monospace',
      );

      final textXOffset =
          (draggingDisplayColIndex == 0 &&
              rawColIdx == 0 &&
              !isHeader &&
              !isTypeRow)
          ? 32.0
          : 12.0;
      final double maxTextWidth = math.max(
        10.0,
        currentColumnWidth - textXOffset - 12.0,
      );

      final textPainter = TextPainter(
        text: TextSpan(text: rawCellText, style: baseStyle),
        textDirection: TextDirection.ltr,
        maxLines: null,
      );
      textPainter.layout(maxWidth: maxTextWidth);
      textPainter.paint(
        canvas,
        Offset(x + textXOffset, y + (currentHeight - textPainter.height) / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant InfiniteTablePainter oldDelegate) {
    return oldDelegate.matrix != matrix ||
        oldDelegate.csvData != csvData ||
        oldDelegate.columnOrder != columnOrder ||
        oldDelegate.columnWidths != columnWidths ||
        oldDelegate.collapsedRows != collapsedRows ||
        oldDelegate.draggingDisplayColIndex != draggingDisplayColIndex ||
        oldDelegate.dragCanvasX != dragCanvasX ||
        oldDelegate.editingVisibleRowIndex != editingVisibleRowIndex ||
        oldDelegate.editingRawColumnIndex != editingRawColumnIndex ||
        oldDelegate.selectionStart != selectionStart ||
        oldDelegate.selectionEnd != selectionEnd ||
        oldDelegate.searchController.currentIndex !=
            searchController.currentIndex ||
        oldDelegate.searchController.results.length !=
            searchController.results.length;
  }
}

class _SelectionRange {
  final int minCol;
  final int maxCol;
  final int minRow;
  final int maxRow;

  const _SelectionRange({
    required this.minCol,
    required this.maxCol,
    required this.minRow,
    required this.maxRow,
  });
}

class _TablePaints {
  final Paint border;
  final Paint headerBg;
  final Paint typeRowBg;
  final Paint badgeBg;
  final Paint arrow;
  final Paint focusedRowBg;
  final Paint placeholderBg;
  final Paint selectionBg;

  _TablePaints(AppTheme theme)
    : border = Paint()
        ..color = theme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
      headerBg = Paint()..color = theme.bg,
      typeRowBg = Paint()..color = theme.surface,
      badgeBg = Paint()..color = theme.textPrimary.withValues(alpha: 0.05),
      arrow = Paint()
        ..color = theme.textPrimary
        ..style = PaintingStyle.fill,
      focusedRowBg = Paint()..color = theme.textPrimary.withValues(alpha: 0.02),
      placeholderBg = Paint()
        ..color = theme.textPrimary.withValues(alpha: 0.03),
      selectionBg = Paint()..color = theme.textPrimary.withValues(alpha: 0.08);
}
