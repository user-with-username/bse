part of '../sc_editor_screen.dart';

mixin _ScEditorTimelinePanelMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildTimelinePanel({
    required TextEditingController frameLabelController,
  }) => Material(
    color: widget.theme.surface,
    child: Column(
      children: [
        _buildTimelineToolbar(frameLabelController),
        _buildTimelineFrameRuler(frameLabelController),
        Divider(height: 1, color: widget.theme.border),
        _buildTimelineLayersHeader(),
        Expanded(child: _buildTimelineLayerRows()),
      ],
    ),
  );
}
