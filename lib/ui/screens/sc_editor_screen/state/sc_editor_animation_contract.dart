part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationActionsContract on BaseEditorState<ScEditorScreen> {
  Widget _animationFooterButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool emphasized = false,
    bool enabled = true,
    Color? iconColor,
  });

  void _applyAnimationScalePreset(double xFactor, double yFactor);

  void _setAnimationPose({required bool start, int? frame});

  bool _hasValidSelectedTweenRange();

  Future<void> _createSelectedTween();

  bool _animationTrackEnabled(int lane);

  List<bool> _animationTrackKeys(
    ScFlashDocument document,
    int layerIndex,
    int frame,
  );

  bool _animationHasSelectedChanges(
    ScTransform start,
    ScTransform end,
    double startAlpha,
    double endAlpha, {
    required bool x,
    required bool y,
    required bool rotation,
    required bool scaleX,
    required bool scaleY,
    required bool shear,
    required bool alpha,
  });

  Future<void> _applyAnimationTween(
    _AnimationStudioResult options,
    int layerIndex,
  );
}
