part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationTrackStateMixin on _ScEditorScreenStateBase {
  @override
  List<bool> _animationTrackKeys(
    ScFlashDocument document,
    int layerIndex,
    int frame,
  ) {
    final visible = document.isLayerVisible(_clipIndex, frame, layerIndex);
    final previousVisible =
        frame > 0 && document.isLayerVisible(_clipIndex, frame - 1, layerIndex);
    final visibilityChanged = frame == 0 ? visible : visible != previousVisible;
    if (!visible) {
      return <bool>[
        false,
        false,
        false,
        false,
        false,
        false,
        false,
        visibilityChanged,
      ];
    }
    final current = document.layerTransform(_clipIndex, frame, layerIndex);
    if (current == null) {
      return <bool>[
        false,
        false,
        false,
        false,
        false,
        false,
        false,
        visibilityChanged,
      ];
    }
    if (frame == 0 || !previousVisible) {
      return <bool>[
        true,
        true,
        true,
        true,
        true,
        true,
        true,
        visibilityChanged,
      ];
    }
    final previous = document.layerTransform(_clipIndex, frame - 1, layerIndex);
    if (previous == null)
      return List<bool>.filled(_trackCount, true, growable: false);
    final a = _decomposeTweenTransform(previous);
    final b = _decomposeTweenTransform(current);
    final currentAlpha =
        document.layerAlpha(_clipIndex, frame, layerIndex) ?? 100.0;
    final previousAlpha =
        document.layerAlpha(_clipIndex, frame - 1, layerIndex) ?? 100.0;
    const epsilon = 0.01;
    return <bool>[
      (current.x - previous.x).abs() > epsilon,
      (current.y - previous.y).abs() > epsilon,
      (a.rotation - b.rotation).abs() > 0.0001,
      (a.scaleX - b.scaleX).abs() > epsilon,
      (a.scaleY - b.scaleY).abs() > epsilon,
      (a.shear - b.shear).abs() > epsilon,
      (currentAlpha - previousAlpha).abs() > epsilon,
      visibilityChanged,
    ];
  }

  @override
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
  }) {
    const epsilon = 0.001;
    if (x && (start.x - end.x).abs() > epsilon) return true;
    if (y && (start.y - end.y).abs() > epsilon) return true;
    final a = _decomposeTweenTransform(start);
    final b = _decomposeTweenTransform(end);
    if (rotation &&
        _tweenAngleDelta(a.rotation, b.rotation, _animationRotationMode).abs() >
            epsilon)
      return true;
    if (scaleX && (a.scaleX - b.scaleX).abs() > epsilon) return true;
    if (scaleY && (a.scaleY - b.scaleY).abs() > epsilon) return true;
    if (shear && (a.shear - b.shear).abs() > epsilon) return true;
    if (alpha && (startAlpha - endAlpha).abs() > epsilon) return true;
    return false;
  }
}
