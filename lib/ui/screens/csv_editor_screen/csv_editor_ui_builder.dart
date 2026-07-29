import 'package:bse/core/constants/strings.dart';
import 'package:bse/core/theme/app_theme.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_cell_editor.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_search_manager.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_top_bar.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_table.dart';
import 'package:bse/ui/state/csv_search_controller.dart';
import 'package:bse/ui/state/csv_selection_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:bse/ui/state/csv_collapse_controller.dart';
import 'package:flutter/material.dart';

class CsvEditorUIBuilder {
  static Widget buildBody({
    required bool isLoading,
    required String? errorMessage,
    required List<List<String>> visibleData,
    required CsvLayoutController layout,
    required CsvColumnController columns,
    required CsvCollapseController collapse,
    required CsvSelectionController selection,
    required CsvCellEditorManager cellEditor,
    required CsvSearchController searchController,
    required CsvSearchManager searchManager,
    required TransformationController transformationController,
    required GlobalKey tableKey,
    required Map<String, TextPainter> textPainterCache,
    required AppTheme theme,
    required AppLanguage language,
    required void Function(TapUpDetails) onTapUp,
    required void Function(LongPressStartDetails) onLongPressStart,
    required void Function(LongPressMoveUpdateDetails) onLongPressMoveUpdate,
    required void Function(LongPressEndDetails) onLongPressEnd,
    required VoidCallback onInteractionStart,
    required VoidCallback onInteractionUpdate,
    required VoidCallback onInteractionEnd,
    required CsvActiveEdit? activeEdit,
    required TextEditingController cellEditTextController,
    required FocusNode cellEditFocusNode,
    required VoidCallback onCellEditSubmitted,
  }) {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: theme.textSecondary),
      );
    }
    if (errorMessage != null) {
      return Center(
        child: Text(
          'Error:\n$errorMessage',
          style: TextStyle(color: theme.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (visibleData.isEmpty) {
      return Center(
        child: Text(
          'No data',
          style: TextStyle(color: theme.textSecondary),
        ),
      );
    }
    return CsvEditorTable(
      tableKey: tableKey,
      transformationController: transformationController,
      visibleData: visibleData,
      activeColumnOrder: columns.activeColumnOrder,
      columnWidths: layout.columnWidths,
      columnPositions: layout.columnPositions,
      rowHeights: layout.rowHeights,
      rowPositions: layout.rowPositions,
      textPainterCache: textPainterCache,
      arrayItemHeight: layout.arrayItemHeight,
      visibleToRawIndexMap: layout.visibleToRawIndexMap,
      parentRowIndices: collapse.parentRowIndices,
      collapsedRows: collapse.collapsedRows,
      searchController: searchController,
      draggingDisplayColIndex: columns.draggingDisplayColIndex,
      dragCanvasX: columns.dragCanvasX,
      editingRawColumnIndex: cellEditor.editingRawColumnIndex,
      editingVisibleRowIndex: cellEditor.editingVisibleRowIndex,
      selectionStart: selection.start,
      selectionEnd: selection.end,
      isSelectingArea: selection.isSelectingArea,
      theme: theme,
      language: language,
      onTapUp: onTapUp,
      onLongPressStart: onLongPressStart,
      onLongPressMoveUpdate: onLongPressMoveUpdate,
      onLongPressEnd: onLongPressEnd,
      onInteractionStart: onInteractionStart,
      onInteractionUpdate: onInteractionUpdate,
      onInteractionEnd: onInteractionEnd,
      activeEdit: activeEdit,
      cellEditTextController: cellEditTextController,
      cellEditFocusNode: cellEditFocusNode,
      onCellEditSubmitted: onCellEditSubmitted,
    );
  }

  static Widget buildTopBar({
    required String fileName,
    required bool isLoading,
    required int visibleRowCount,
    required int selectedCellCount,
    required bool isSearchFieldVisible,
    required TextEditingController searchTextController,
    required FocusNode searchFocusNode,
    required CsvSearchController searchController,
    required AppTheme theme,
    required AppLanguage language,
    required ValueChanged<String> onSearchChanged,
    required void Function(bool) onToggleSearch,
    required VoidCallback onSave,
    required VoidCallback onShowColumnSettings,
    required VoidCallback onClose,
  }) {
    return CsvEditorTopBar(
      fileName: fileName,
      isLoading: isLoading,
      visibleRowCount: visibleRowCount,
      selectedCellCount: selectedCellCount,
      isSearchFieldVisible: isSearchFieldVisible,
      searchTextController: searchTextController,
      searchFocusNode: searchFocusNode,
      searchController: searchController,
      theme: theme,
      language: language,
      onSearchChanged: onSearchChanged,
      onToggleSearch: onToggleSearch,
      onSave: onSave,
      onShowColumnSettings: onShowColumnSettings,
      onClose: onClose,
    );
  }
}