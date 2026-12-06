part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineUiApiContract on BaseEditorState<ScEditorScreen> {
  Widget _buildTimelineToolbar(TextEditingController frameLabelController);
  Widget _buildTimelineFrameRuler(TextEditingController frameLabelController);
  Widget _buildTimelineLayersHeader();
  Widget _buildTimelineLayerRows();
}
