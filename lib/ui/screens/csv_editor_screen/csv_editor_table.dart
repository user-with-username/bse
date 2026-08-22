import 'package:bse/core/models/cell_position.dart';
import 'package:bse/ui/canvas/painting/infinite_table_painter.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/strings.dart';
import '../../state/csv_search_controller.dart';
import 'csv_cell_edit_overlay.dart';

class CsvActiveEdit {
  final double x;
  final double y;
  final double width;
  final double height;
  final double leftPadding;

  const CsvActiveEdit({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.leftPadding,
  });
}

class CsvEditorTable extends StatelessWidget {
  final GlobalKey tableKey;
  final TransformationController transformationController;

  final List<List<String>> visibleData;
  final List<int> activeColumnOrder;
  final List<double> columnWidths;
  final List<double> columnPositions;
  final List<double> rowHeights;
  final List<double> rowPositions;
  final Map<String, TextPainter> textPainterCache;
  final double arrayItemHeight;
  final List<int> visibleToRawIndexMap;
  final Set<int> parentRowIndices;
  final Map<int, bool> collapsedRows;
  final CsvSearchController searchController;

  final int? draggingDisplayColIndex;
  final double? dragCanvasX;
  final int? editingRawColumnIndex;
  final int? editingVisibleRowIndex;
  final CellPosition? selectionStart;
  final CellPosition? selectionEnd;
  final bool isSelectingArea;

  final AppTheme theme;
  final AppLanguage language;

  final GestureTapUpCallback onTapUp;
  final GestureLongPressStartCallback onLongPressStart;
  final GestureLongPressMoveUpdateCallback onLongPressMoveUpdate;
  final GestureLongPressEndCallback onLongPressEnd;
  final VoidCallback onInteractionStart;
  final VoidCallback onInteractionUpdate;
  final VoidCallback onInteractionEnd;

  final CsvActiveEdit? activeEdit;
  final TextEditingController cellEditTextController;
  final FocusNode cellEditFocusNode;
  final VoidCallback onCellEditSubmitted;

  const CsvEditorTable({
    super.key,
    required this.tableKey,
    required this.transformationController,
    required this.visibleData,
    required this.activeColumnOrder,
    required this.columnWidths,
    required this.columnPositions,
    required this.rowHeights,
    required this.rowPositions,
    required this.textPainterCache,
    required this.arrayItemHeight,
    required this.visibleToRawIndexMap,
    required this.parentRowIndices,
    required this.collapsedRows,
    required this.searchController,
    required this.draggingDisplayColIndex,
    required this.dragCanvasX,
    required this.editingRawColumnIndex,
    required this.editingVisibleRowIndex,
    required this.selectionStart,
    required this.selectionEnd,
    required this.isSelectingArea,
    required this.theme,
    required this.language,
    required this.onTapUp,
    required this.onLongPressStart,
    required this.onLongPressMoveUpdate,
    required this.onLongPressEnd,
    required this.onInteractionStart,
    required this.onInteractionUpdate,
    required this.onInteractionEnd,
    required this.activeEdit,
    required this.cellEditTextController,
    required this.cellEditFocusNode,
    required this.onCellEditSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    if (columnPositions.isEmpty || columnWidths.isEmpty) {
      return const SizedBox();
    }

    final double totalWidth = columnPositions.last + columnWidths.last;
    final double totalHeight = rowPositions.last + rowHeights.last;

    return ClipRRect(
      key: tableKey,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        color: theme.surface,
        child: GestureDetector(
          onTapUp: onTapUp,
          onLongPressStart: onLongPressStart,
          onLongPressMoveUpdate: onLongPressMoveUpdate,
          onLongPressEnd: onLongPressEnd,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return AnimatedBuilder(
                animation: transformationController,
                builder: (context, child) {
                  return InteractiveViewer(
                    transformationController: transformationController,
                    constrained: false,
                    panEnabled: !isSelectingArea,
                    scaleEnabled: !isSelectingArea,
                    minScale: 0.15,
                    maxScale: 2.5,
                    boundaryMargin: const EdgeInsets.all(0),
                    onInteractionStart: (_) => onInteractionStart(),
                    onInteractionUpdate: (_) => onInteractionUpdate(),
                    onInteractionEnd: (_) => onInteractionEnd(),
                    child: SizedBox(
                      width: totalWidth,
                      height: totalHeight,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: Size(totalWidth, totalHeight),
                            painter: InfiniteTablePainter(
                              csvData: visibleData,
                              columnOrder: activeColumnOrder,
                              columnWidths: columnWidths,
                              columnPositions: columnPositions,
                              rowHeights: rowHeights,
                              rowPositions: rowPositions,
                              matrix: transformationController.value,
                              textCache: textPainterCache,
                              viewportWidth: constraints.maxWidth,
                              viewportHeight: constraints.maxHeight,
                              arrayItemHeight: arrayItemHeight,
                              visibleToRawIndexMap: visibleToRawIndexMap,
                              parentRowIndices: parentRowIndices,
                              collapsedRows: collapsedRows,
                              searchController: searchController,
                              draggingDisplayColIndex: draggingDisplayColIndex,
                              dragCanvasX: dragCanvasX,
                              editingVisibleRowIndex: editingVisibleRowIndex,
                              editingRawColumnIndex: editingRawColumnIndex,
                              selectionStart: selectionStart,
                              selectionEnd: selectionEnd,
                              theme: theme,
                              language: language,
                            ),
                          ),
                          if (activeEdit != null)
                            CsvCellEditOverlay(
                              x: activeEdit!.x,
                              y: activeEdit!.y,
                              width: activeEdit!.width,
                              height: activeEdit!.height,
                              leftPadding: activeEdit!.leftPadding,
                              controller: cellEditTextController,
                              focusNode: cellEditFocusNode,
                              theme: theme,
                              onSubmitted: onCellEditSubmitted,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
