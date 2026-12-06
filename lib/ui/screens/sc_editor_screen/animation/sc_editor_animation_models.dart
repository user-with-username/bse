part of '../sc_editor_screen.dart';

class _AnimationFrameSnapshot {
  final bool visible;
  final ScTransform? transform;
  final double alpha;

  const _AnimationFrameSnapshot({
    required this.visible,
    required this.transform,
    required this.alpha,
  });
}

class _AnimationStudioResult {
  final String tweenKind;
  final String ease;
  final String rotationMode;
  final bool includeX;
  final bool includeY;
  final bool includeRotation;
  final bool includeScaleX;
  final bool includeScaleY;
  final bool includeShear;
  final bool includeAlpha;
  final bool orientToPath;
  final double arcAmount;
  final double easeX1;
  final double easeY1;
  final double easeX2;
  final double easeY2;

  const _AnimationStudioResult({
    required this.tweenKind,
    required this.ease,
    required this.rotationMode,
    required this.includeX,
    required this.includeY,
    required this.includeRotation,
    required this.includeScaleX,
    required this.includeScaleY,
    required this.includeShear,
    required this.includeAlpha,
    required this.orientToPath,
    required this.arcAmount,
    required this.easeX1,
    required this.easeY1,
    required this.easeX2,
    required this.easeY2,
  });
}
