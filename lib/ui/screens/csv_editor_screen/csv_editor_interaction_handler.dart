import 'package:bse/core/models/cell_position.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_cell_editor.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_data_manager.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:bse/ui/state/csv_collapse_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_selection_controller.dart';
import 'package:bse/ui/state/csv_autoscroll_controller.dart';
import 'package:bse/ui/state/position_index.dart';
import 'package:flutter/material.dart';

import 'dart:math' as math;

class CsvInteractionHandler {
  final CsvLayoutController layout;
  final CsvSelectionController selection;
  final CsvAutoScrollController autoScroll;
  final CsvColumnController columns;
  final CsvCollapseController collapse;
  final CsvDataManager dataManager;
  final CsvCellEditorManager cellEditor;
  final TransformationController transformationController;
  final GlobalKey tableKey;

  final void Function(Offset globalPosition, int rowIndex, int colIndex)
  showCellContextMenu;
  final void Function(Offset globalPosition, int rawColIdx, int clickedRowIdx)
  showColumnHeaderMenu;
  final void Function(int clickedRowIndex) openRowDiffDialog;

  bool _isLongPress = false;
  bool _wasDragged = false;

  static const double _approxCharWidth = 7.8;

  CsvInteractionHandler({
    required this.layout,
    required this.selection,
    required this.autoScroll,
    required this.columns,
    required this.collapse,
    required this.dataManager,
    required this.cellEditor,
    required this.transformationController,
    required this.tableKey,
    required this.showCellContextMenu,
    required this.showColumnHeaderMenu,
    required this.openRowDiffDialog,
  });

  Offset _canvasPositionOf(Offset localPosition) {
    final double scale = transformationController.value.getMaxScaleOnAxis();
    final double translationX = transformationController.value.storage[12];
    final double translationY = transformationController.value.storage[13];
    return Offset(
      (localPosition.dx - translationX) / scale,
      (localPosition.dy - translationY) / scale,
    );
  }

  int _hitTestRow(double canvasY) =>
      PositionIndex.locate(layout.rowPositions, canvasY);

  int _hitTestColumn(double canvasX) =>
      PositionIndex.locate(layout.columnPositions, canvasX);

  bool _isCellInsideSelection(int row, int col) {
    if (!selection.hasSelection ||
        selection.start == null ||
        selection.end == null) {
      return false;
    }
    final start = selection.start!;
    final end = selection.end!;
    final int minRow = start.visibleRowIndex < end.visibleRowIndex
        ? start.visibleRowIndex
        : end.visibleRowIndex;
    final int maxRow = start.visibleRowIndex > end.visibleRowIndex
        ? start.visibleRowIndex
        : end.visibleRowIndex;
    final int minCol = start.rawColumnIndex < end.rawColumnIndex
        ? start.rawColumnIndex
        : end.rawColumnIndex;
    final int maxCol = start.rawColumnIndex > end.rawColumnIndex
        ? start.rawColumnIndex
        : end.rawColumnIndex;
    return row >= minRow && row <= maxRow && col >= minCol && col <= maxCol;
  }

  void onTableTap(TapUpDetails details) {
    if (layout.visibleData.isEmpty ||
        layout.rowPositions.isEmpty ||
        layout.columnWidths.isEmpty) {
      return;
    }

    if (cellEditor.isEditing) {
      cellEditor.commitEditing();
    }

    if (_isLongPress) {
      _isLongPress = false;
      return;
    }

    final canvas = _canvasPositionOf(details.localPosition);
    final int clickedVisibleRow = _hitTestRow(canvas.dy);
    final int clickedDisplayColIdx = _hitTestColumn(canvas.dx);
    final activeColumnOrder = columns.activeColumnOrder;

    if (clickedVisibleRow < 0 ||
        clickedVisibleRow >= layout.visibleData.length) {
      return;
    }
    if (clickedDisplayColIdx < 0 ||
        clickedDisplayColIdx >= activeColumnOrder.length) {
      return;
    }

    final int rawColIdx = activeColumnOrder[clickedDisplayColIdx];

    if (selection.hasSelection) {
      selection.clear();
    }

    if (clickedDisplayColIdx == 0 && rawColIdx == 0 && clickedVisibleRow >= 2) {
      final int originalRawIdx = layout.visibleToRawIndexMap[clickedVisibleRow];
      if (collapse.isParent(originalRawIdx)) {
        collapse.toggle(originalRawIdx);
        dataManager.updateVisibleData();
        return;
      }
    }

    if (clickedVisibleRow >= 2) {
      final int rawRowIndex = layout.visibleToRawIndexMap[clickedVisibleRow];
      final String currentValue =
          rawColIdx < dataManager.rawCsvData[rawRowIndex].length
          ? dataManager.rawCsvData[rawRowIndex][rawColIdx]
          : '';

      final double cellX = layout.columnPositions[clickedDisplayColIdx];
      final double textXOffset =
          (clickedDisplayColIdx == 0 &&
              rawColIdx == 0 &&
              collapse.isParent(rawRowIndex))
          ? 32.0
          : 12.0;
      final double tapOffsetInCell = math.max(
        0.0,
        canvas.dx - cellX - textXOffset,
      );

      int targetCursorOffset = (tapOffsetInCell / _approxCharWidth).round();

      cellEditor.beginEditing(
        visibleRowIndex: clickedVisibleRow,
        rawColumnIndex: rawColIdx,
        currentValue: currentValue,
        cursorOffset: targetCursorOffset,
      );
    }
  }

  void onLongPressStart(LongPressStartDetails details) {
    if (layout.columnPositions.isEmpty || layout.columnWidths.isEmpty) return;

    final canvas = _canvasPositionOf(details.localPosition);
    final int displayColIdx = _hitTestColumn(canvas.dx);
    final int clickedRowIdx = _hitTestRow(canvas.dy);
    final activeColumnOrder = columns.activeColumnOrder;

    if (displayColIdx < 0 || displayColIdx >= activeColumnOrder.length) return;
    final rawColIdx = activeColumnOrder[displayColIdx];

    if (canvas.dy <= layout.baseRowHeight) {
      columns.beginDrag(displayColIdx, canvas.dx);
      return;
    }

    if (clickedRowIdx >= 2) {
      _isLongPress = true;
      _wasDragged = false;

      final CellPosition clickedPos = CellPosition(clickedRowIdx, rawColIdx);

      final bool isInsideSelection = _isCellInsideSelection(
        clickedRowIdx,
        rawColIdx,
      );

      if (isInsideSelection && selection.hasSelection) {
        return;
      } else {
        selection.begin(clickedPos);
        cellEditor.stopEditing();
      }

      autoScroll.start(
        globalPosition: details.globalPosition,
        viewportKey: tableKey,
        transformationController: transformationController,
        columnPositions: layout.columnPositions,
        columnWidths: layout.columnWidths,
        rowPositions: layout.rowPositions,
        rowHeights: layout.rowHeights,
        shouldContinue: () => selection.isSelectingArea,
        onTick: (pos) => _updateSelectionFromGlobalPosition(pos),
      );
      return;
    }

    showColumnHeaderMenu(details.globalPosition, rawColIdx, clickedRowIdx);
  }

  void onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (selection.isSelectingArea && selection.start != null) {
      _wasDragged = true;
      autoScroll.updateLastPosition(details.globalPosition);
      _updateSelectionFromGlobalPosition(details.globalPosition);
      return;
    }

    if (!columns.isDragging) return;

    final canvas = _canvasPositionOf(details.localPosition);
    columns.updateDragX(canvas.dx);

    final swapped = columns.maybeSwapWithNeighbour(
      columnPositions: layout.columnPositions,
      columnWidths: layout.columnWidths,
      currentCanvasX: canvas.dx,
    );
    if (swapped) {
      dataManager.updateVisibleData();
    }
  }

  void onLongPressEnd(LongPressEndDetails details) {
    autoScroll.stop();

    if (selection.isSelectingArea) {
      selection.endDrag();
    }

    if (_isLongPress && !_wasDragged && selection.hasSelection) {
      if (selection.start != null && selection.end != null) {
        final start = selection.start!;
        final bool shouldShowMenu = _isCellInsideSelection(
          start.visibleRowIndex,
          start.rawColumnIndex,
        );
        if (shouldShowMenu) {
          showCellContextMenu(
            details.globalPosition,
            start.visibleRowIndex,
            start.rawColumnIndex,
          );
        } else {
          _isLongPress = false;
        }
      } else {
        _isLongPress = false;
      }
    } else {
      _isLongPress = false;
    }

    if (columns.isDragging) {
      columns.endDrag();
    }
  }

  void _updateSelectionFromGlobalPosition(Offset globalPosition) {
    final RenderBox? renderBox =
        tableKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final Offset localPos = renderBox.globalToLocal(globalPosition);
    final canvas = _canvasPositionOf(localPos);

    int hoverRowIdx = 2;
    for (int r = 2; r < layout.rowPositions.length; r++) {
      final double rTop = layout.rowPositions[r];
      final double rBot = rTop + layout.rowHeights[r];
      if (canvas.dy >= rTop && canvas.dy < rBot) {
        hoverRowIdx = r;
        break;
      } else if (canvas.dy >= rBot && r == layout.rowPositions.length - 1) {
        hoverRowIdx = r;
      }
    }
    hoverRowIdx = hoverRowIdx.clamp(2, layout.visibleData.length - 1);

    final int hoverDisplayColIdx = _hitTestColumn(canvas.dx);
    final activeColumnOrder = columns.activeColumnOrder;

    if (hoverDisplayColIdx >= 0 &&
        hoverDisplayColIdx < activeColumnOrder.length) {
      final rawColIdx = activeColumnOrder[hoverDisplayColIdx];
      if (selection.end?.visibleRowIndex != hoverRowIdx ||
          selection.end?.rawColumnIndex != rawColIdx) {
        _wasDragged = true;
        selection.updateEnd(CellPosition(hoverRowIdx, rawColIdx));
      }
    }
  }

  bool get isLongPress => _isLongPress;
  bool get wasDragged => _wasDragged;
  void resetLongPress() {
    _isLongPress = false;
    _wasDragged = false;
  }
}
