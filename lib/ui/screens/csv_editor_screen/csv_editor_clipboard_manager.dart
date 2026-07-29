import 'package:bse/ui/screens/csv_editor_screen/csv_editor_data_manager.dart';
import 'package:bse/ui/state/csv_selection_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:flutter/services.dart';

class CsvClipboardManager {
  final CsvSelectionController selection;
  final CsvLayoutController layout;
  final CsvColumnController columns;
  final CsvDataManager dataManager;

  CsvClipboardManager({
    required this.selection,
    required this.layout,
    required this.columns,
    required this.dataManager,
  });

  Future<void> copySelectedAreaToClipboard() async {
    if (!selection.hasSelection || selection.start == null) {
      return;
    }
    await selection.copyToClipboard(
      layout.visibleData,
      columns.activeColumnOrder,
    );
  }

  Future<void> pasteFromClipboard() async {
    if (!selection.hasSelection ||
        selection.start == null ||
        selection.end == null) {
      return;
    }

    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data == null || data.text == null || data.text!.isEmpty) {
      return;
    }

    final String text = data.text!;
    final lines = text.split('\n').where((l) => l.isNotEmpty).toList();
    if (lines.isEmpty) return;

    String delimiter = '\t';
    if (!lines.any((l) => l.contains('\t'))) {
      delimiter = ',';
    }

    final List<List<String>> pasteData = [];
    for (var line in lines) {
      final cells = line.split(delimiter).map((s) => s.trim()).toList();
      pasteData.add(cells);
    }

    final start = selection.start!;
    final end = selection.end!;
    int minRow = start.visibleRowIndex < end.visibleRowIndex
        ? start.visibleRowIndex
        : end.visibleRowIndex;
    int maxRow = start.visibleRowIndex > end.visibleRowIndex
        ? start.visibleRowIndex
        : end.visibleRowIndex;
    int minCol = start.rawColumnIndex < end.rawColumnIndex
        ? start.rawColumnIndex
        : end.rawColumnIndex;
    int maxCol = start.rawColumnIndex > end.rawColumnIndex
        ? start.rawColumnIndex
        : end.rawColumnIndex;

    int selectedRows = maxRow - minRow + 1;
    int selectedCols = maxCol - minCol + 1;

    final newRawData = List<List<String>>.from(dataManager.rawCsvData);
    for (int r = 0; r < pasteData.length && r < selectedRows; r++) {
      for (int c = 0; c < pasteData[r].length && c < selectedCols; c++) {
        int rawRow = layout.visibleToRawIndexMap[minRow + r];
        int rawCol = minCol + c;
        String val = pasteData[r][c];
        while (newRawData[rawRow].length <= rawCol) {
          newRawData[rawRow].add('');
        }
        newRawData[rawRow][rawCol] = val;
      }
    }
    dataManager.updateRawData(newRawData);
  }

  void clearSelectedArea() {
    if (!selection.hasSelection || selection.start == null) return;
    selection.clearSelectedCells(
      dataManager.rawCsvData,
      layout.visibleToRawIndexMap,
      columns.activeColumnOrder,
    );
    dataManager.updateVisibleData();
  }
}
