part of '../sc_editor_screen.dart';

mixin _ScEditorStageUiApiContract on BaseEditorState<ScEditorScreen> {
  Rect? _stageSceneBounds();
  void _scheduleStageViewportAspectUpdate(double aspect);
  void _scheduleStageQualityUpgrade();
  ScTransform _setLayerTransformWithinStage(
    ScFlashDocument document,
    int clipIndex,
    int frameIndex,
    int layerIndex,
    ScTransform transform,
  );
  void _centerLayerOnStage(
    ScFlashDocument document,
    int clipIndex,
    int frameIndex,
    int layerIndex,
  );
  Offset _clampStageDragDelta(int layerIndex, Offset delta, Offset sceneScale);
  Widget _buildStageImageArea(BoxConstraints constraints);
  Widget _buildStageFallback();
  Widget _buildStagePlaybackBadge();
  Widget _buildStageRenderOverlay();
  Widget _buildStageDiagnosticsBadge();
  Widget _buildStageSelectionHint();
  Widget _buildStageSelectedObjectBadge();
  Widget _buildStageFrameCounter();
}
