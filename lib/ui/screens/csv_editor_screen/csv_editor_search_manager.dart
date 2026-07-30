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
    if (!searchController.hasResults || searchController.currentIndex == -1) {
      return;
    }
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

    final double cellViewX = cellX * currentScale;
    final double cellViewY = cellY * currentScale;
    final double cellViewWidth = cellWidth * currentScale;
    final double cellViewHeight = cellHeight * currentScale;

    final double cellCenterX = cellViewX + cellViewWidth / 2;
    final double cellCenterY = cellViewY + cellViewHeight / 2;

    double targetTx = viewWidth / 2 - cellCenterX;
    double targetTy = viewHeight / 2 - cellCenterY;

    final double totalWidth =
        layout.columnPositions.last + layout.columnWidths.last;
    final double totalHeight =
        layout.rowPositions.last + layout.rowHeights.last;

    final double minTx = viewWidth - totalWidth * currentScale;
    final double maxTx = 0.0;
    final double minTy = viewHeight - totalHeight * currentScale;
    final double maxTy = 0.0;

    if (totalWidth * currentScale < viewWidth) {
      targetTx = (viewWidth - totalWidth * currentScale) / 2;
    } else {
      targetTx = targetTx.clamp(minTx, maxTx);
    }

    if (totalHeight * currentScale < viewHeight) {
      targetTy = (viewHeight - totalHeight * currentScale) / 2;
    } else {
      targetTy = targetTy.clamp(minTy, maxTy);
    }

    transformationController.value = Matrix4.identity()
      // ignore: deprecated_member_use
      ..translate(targetTx, targetTy)
      // ignore: deprecated_member_use
      ..scale(currentScale);
  }

  void clearSearch() {
    searchController.clear();
  }
}
