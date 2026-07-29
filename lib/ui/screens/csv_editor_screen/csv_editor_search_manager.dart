import 'package:bse/core/models/search_result.dart';
import 'package:bse/ui/state/csv_search_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:flutter/material.dart';

class CsvSearchManager {
  final CsvSearchController searchController;
  final CsvLayoutController layout;
  final CsvColumnController columns;
  final TransformationController transformationController;
  final GlobalKey tableKey;

  CsvSearchManager({
    required this.searchController,
    required this.layout,
    required this.columns,
    required this.transformationController,
    required this.tableKey,
  });

  void performSearch(String query, List<List<String>> visibleData) {
    searchController.performSearch(
      query,
      visibleData,
      columns.activeColumnOrder,
    );
  }

  void scrollToCurrentResult() {
    if (!searchController.hasResults || searchController.currentIndex == -1)
      return;
    final result = searchController.results[searchController.currentIndex];
    _scrollToSearchResult(result);
  }

  void _scrollToSearchResult(SearchResult result) {
    final displayColIndex = columns.activeColumnOrder.indexOf(
      result.columnIndex,
    );
    if (displayColIndex == -1) return;

    if (layout.rowPositions.isEmpty ||
        layout.columnPositions.isEmpty ||
        result.visibleRowIndex >= layout.rowPositions.length ||
        displayColIndex >= layout.columnPositions.length) {
      return;
    }

    final double cellX = layout.columnPositions[displayColIndex];
    final double cellWidth = layout.columnWidths[displayColIndex];
    final double cellY = layout.rowPositions[result.visibleRowIndex];
    final double cellHeight = layout.rowHeights[result.visibleRowIndex];

    final RenderBox? renderBox =
        tableKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final double viewWidth = renderBox.size.width;
    final double viewHeight = renderBox.size.height;
    final double currentScale = transformationController.value
        .getMaxScaleOnAxis();

    double targetX =
        -(cellX * currentScale) +
        (viewWidth / 2) -
        (cellWidth * currentScale / 2);
    double targetY =
        -(cellY * currentScale) +
        (viewHeight / 2) -
        (cellHeight * currentScale / 2);

    final double totalWidth =
        layout.columnPositions.last + layout.columnWidths.last;
    final double totalHeight =
        layout.rowPositions.last + layout.rowHeights.last;

    final double minX = viewWidth - (totalWidth * currentScale);
    final double minY = viewHeight - (totalHeight * currentScale);

    targetX = totalWidth * currentScale < viewWidth
        ? 0.0
        : targetX.clamp(minX, 0.0);
    targetY = totalHeight * currentScale < viewHeight
        ? 0.0
        : targetY.clamp(minY, 0.0);

    final Matrix4 translationMatrix = Matrix4.translationValues(
      targetX,
      targetY,
      0.0,
    );
    final Matrix4 scaleMatrix = Matrix4.diagonal3Values(
      currentScale,
      currentScale,
      1.0,
    );
    transformationController.value = translationMatrix * scaleMatrix;
  }

  void clearSearch() {
    searchController.clear();
  }
}
