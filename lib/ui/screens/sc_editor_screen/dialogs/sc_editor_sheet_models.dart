part of '../sc_editor_screen.dart';

enum _ScClipPickerActionType { preview }

class _ScClipPickerAction {
  final int index;
  final _ScClipPickerActionType type;

  const _ScClipPickerAction.preview(this.index)
      : type = _ScClipPickerActionType.preview;
}
