import 'package:flutter/material.dart';

class CsvCellEditorController {
  final TextEditingController textController = TextEditingController();
  final FocusNode focusNode = FocusNode();

  int? editingVisibleRowIndex;
  int? editingRawColumnIndex;

  bool get isEditing =>
      editingVisibleRowIndex != null && editingRawColumnIndex != null;

  void beginEditing({
    required int visibleRowIndex,
    required int rawColumnIndex,
    required String currentValue,
    required int cursorOffset,
  }) {
    editingVisibleRowIndex = visibleRowIndex;
    editingRawColumnIndex = rawColumnIndex;
    textController.text = currentValue;
    textController.selection = TextSelection.collapsed(
      offset: cursorOffset.clamp(0, currentValue.length),
    );
  }

  void stopEditing() {
    editingVisibleRowIndex = null;
    editingRawColumnIndex = null;
    focusNode.unfocus();
  }

  void dispose() {
    textController.dispose();
    focusNode.dispose();
  }
}
