part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationUiApiContract on BaseEditorState<ScEditorScreen> {
  Widget _animationTinyChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  });

  Widget _animationPropertyToggle(String label, bool value, VoidCallback onTap);

  Widget _animationSectionLabel(String text);

  Widget _buildCustomEaseEditor();

  Widget _buildMotionPathEditor();

  Widget _buildAnimationPoseButton({required bool start});

  Widget _animationTrackMarker(bool active, {bool tweenFill = false});

  Widget _buildAnimationFrameTracks(
    ScFlashDocument document,
    int selectedLayer,
  );

  Widget _buildAnimationTrackControls(
    ScFlashDocument document,
    int selectedLayer,
  );

  Widget _buildAnimationPoseTab(ScFlashDocument document, int selectedLayer);

  Widget _buildAnimationLayersTab(ScFlashDocument document, int selectedLayer);

  Widget _buildAnimationStudioHeader(String layerName);

  Widget _buildAnimationStudioFooter();

  void _rollbackFailedTween(
    ScFlashDocument document,
    int clipIndex,
    int startFrame,
    int insertedFrames,
    int layerIndex,
    Map<int, _AnimationFrameSnapshot> snapshots,
  );
}
