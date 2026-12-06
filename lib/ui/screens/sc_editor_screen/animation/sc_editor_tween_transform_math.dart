part of '../sc_editor_screen.dart';

ScTransform _interpolateTweenTransform(
  ScTransform from,
  ScTransform to,
  double t, {
  required String rotationMode,
  required bool interpolateScaleX,
  required bool interpolateScaleY,
  bool interpolateX = true,
  bool interpolateY = true,
  bool interpolateShear = true,
  required double arcAmount,
  required bool orientToPath,
  double? targetRotationRadians,
}) {
  final a = _decomposeTweenTransform(from);
  final b = _decomposeTweenTransform(to);
  final progress = t.clamp(0.0, 1.0).toDouble();
  final requestedEndRotation = targetRotationRadians ?? b.rotation;
  final rawRotationDelta = requestedEndRotation - a.rotation;

  final rotationDelta =
      rotationMode == 'auto' && rawRotationDelta.abs() >= math.pi * 2 - 0.0001
      ? rawRotationDelta
      : _tweenAngleDelta(a.rotation, requestedEndRotation, rotationMode);
  final rotation = a.rotation + rotationDelta * progress;
  final scaleX = interpolateScaleX
      ? a.scaleX + (b.scaleX - a.scaleX) * progress
      : a.scaleX;
  final scaleY = interpolateScaleY
      ? a.scaleY + (b.scaleY - a.scaleY) * progress
      : a.scaleY;
  final shear = interpolateShear
      ? a.shear + (b.shear - a.shear) * progress
      : a.shear;

  final dx = b.x - a.x;
  final dy = b.y - a.y;
  final distance = math.sqrt(dx * dx + dy * dy);
  final normalX = distance > 0.000001 ? -dy / distance : 0.0;
  final normalY = distance > 0.000001 ? dx / distance : 0.0;
  final pathFactor = 4 * progress * (1 - progress);
  final x = interpolateX
      ? a.x +
            dx * progress +
            (interpolateY ? normalX * arcAmount * pathFactor : 0.0)
      : a.x;
  final y = interpolateY
      ? a.y +
            dy * progress +
            (interpolateX ? normalY * arcAmount * pathFactor : 0.0)
      : a.y;

  var finalRotation = rotation;
  if (orientToPath && arcAmount.abs() > 0.001 && distance > 0.000001) {
    final tangentX = dx + normalX * 4 * arcAmount * (1 - 2 * progress);
    final tangentY = dy + normalY * 4 * arcAmount * (1 - 2 * progress);
    final tangentAngle = math.atan2(tangentY, tangentX);
    final startTangent = math.atan2(
      dy + normalY * 4 * arcAmount,
      dx + normalX * 4 * arcAmount,
    );
    final endTangent = math.atan2(
      dy - normalY * 4 * arcAmount,
      dx - normalX * 4 * arcAmount,
    );
    final tangentDelta = _tweenAngleDelta(startTangent, endTangent, 'auto');
    final referenceTangent = startTangent + tangentDelta * progress;
    final correction = _tweenAngleDelta(referenceTangent, tangentAngle, 'auto');
    finalRotation += correction;
  }

  final cosA = math.cos(finalRotation);
  final sinA = math.sin(finalRotation);
  return ScTransform(
    a: cosA * scaleX,
    b: sinA * scaleX,
    c: cosA * shear - sinA * scaleY,
    d: sinA * shear + cosA * scaleY,
    x: x,
    y: y,
  );
}
