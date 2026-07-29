import 'package:bse/ui/screens/csv_editor_screen/csv_editor_data_manager.dart';
import 'package:bse/ui/state/csv_cell_editor_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:flutter/material.dart';

class CsvCellEditorManager {
  final CsvCellEditorController controller;
  final CsvLayoutController layout;
  final CsvDataManager dataManager;
  final VoidCallback onCommit;

  CsvCellEditorManager({
    required this.controller,
    required this.layout,
    required this.dataManager,
    required this.onCommit,
  });

  bool get isEditing => controller.isEditing;
  int? get editingVisibleRowIndex => controller.editingVisibleRowIndex;
  int? get editingRawColumnIndex => controller.editingRawColumnIndex;
  TextEditingController get textController => controller.textController;
  FocusNode get focusNode => controller.focusNode;

  void beginEditing({
    required int visibleRowIndex,
    required int rawColumnIndex,
    required String currentValue,
    int cursorOffset = 0,
  }) {
    controller.beginEditing(
      visibleRowIndex: visibleRowIndex,
      rawColumnIndex: rawColumnIndex,
      currentValue: currentValue,
      cursorOffset: cursorOffset,
    );
  }

  void stopEditing() {
    controller.stopEditing();
  }

  void commitEditing() {
    if (!controller.isEditing) return;
    final visibleRow = controller.editingVisibleRowIndex!;
    final rawCol = controller.editingRawColumnIndex!;
    final rawRow = layout.visibleToRawIndexMap[visibleRow];
    final newValue = controller.textController.text;
    final oldValue = rawCol < dataManager.rawCsvData[rawRow].length
        ? dataManager.rawCsvData[rawRow][rawCol]
        : '';
    final changed = oldValue != newValue;

    if (changed) {
      dataManager.edit(visibleRow, rawCol, newValue);
    }
    controller.stopEditing();
    onCommit();
  }

  void cancelEditing() {
    controller.stopEditing();
  }
}
