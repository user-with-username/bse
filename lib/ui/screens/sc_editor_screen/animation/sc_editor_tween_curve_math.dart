part of '../sc_editor_screen.dart';

class _ScTweenAffineParts {
  final double x;
  final double y;
  final double rotation;
  final double scaleX;
  final double scaleY;
  final double shear;

  const _ScTweenAffineParts({
    required this.x,
    required this.y,
    required this.rotation,
    required this.scaleX,
    required this.scaleY,
    required this.shear,
  });
}

_ScTweenAffineParts _decomposeTweenTransform(ScTransform value) {
  final scaleX = math.sqrt(value.a * value.a + value.b * value.b);
  if (scaleX < 0.000001) {
    final scaleY = math.sqrt(value.c * value.c + value.d * value.d);
    return _ScTweenAffineParts(
      x: value.x,
      y: value.y,
      rotation: math.atan2(-value.c, value.d),
      scaleX: 0,
      scaleY: scaleY,
      shear: 0,
    );
  }
  final rotation = math.atan2(value.b, value.a);
  final cosA = math.cos(rotation);
  final sinA = math.sin(rotation);
  return _ScTweenAffineParts(
    x: value.x,
    y: value.y,
    rotation: rotation,
    scaleX: scaleX,
    scaleY: -sinA * value.c + cosA * value.d,
    shear: cosA * value.c + sinA * value.d,
  );
}

double _tweenAngleDelta(double from, double to, String mode) {
  var delta = to - from;
  if (mode == 'cw') {
    while (delta < 0) {
      delta += math.pi * 2;
    }
  } else if (mode == 'ccw') {
    while (delta > 0) {
      delta -= math.pi * 2;
    }
  } else {
    while (delta > math.pi) {
      delta -= math.pi * 2;
    }
    while (delta < -math.pi) {
      delta += math.pi * 2;
    }
  }
  return delta;
}

double _tweenEase(
  double value,
  String ease, {
  double customX1 = 0.25,
  double customY1 = 0.10,
  double customX2 = 0.25,
  double customY2 = 1.0,
}) {
  final t = value.clamp(0.0, 1.0).toDouble();
  switch (ease) {
    case 'linear':
      return t;
    case 'in':
      return t * t;
    case 'out':
      return 1 - (1 - t) * (1 - t);
    case 'inOut':
      return t * t * (3 - 2 * t);
    case 'back':
      const c1 = 1.70158;
      const c3 = c1 + 1;
      return (1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2)).toDouble();
    case 'bounce':
      const n1 = 7.5625;
      const d1 = 2.75;
      if (t < 1 / d1) return n1 * t * t;
      if (t < 2 / d1) {
        final x = t - 1.5 / d1;
        return n1 * x * x + 0.75;
      }
      if (t < 2.5 / d1) {
        final x = t - 2.25 / d1;
        return n1 * x * x + 0.9375;
      }
      final x = t - 2.625 / d1;
      return n1 * x * x + 0.984375;
    case 'elastic':
      if (t == 0 || t == 1) return t;
      return (math.pow(2, -10 * t) *
                  math.sin((t * 10 - 0.75) * (2 * math.pi / 3)) +
              1)
          .toDouble();
    case 'custom':
      return _cubicBezierEase(
        t,
        customX1: customX1,
        customY1: customY1,
        customX2: customX2,
        customY2: customY2,
      );
    case 'classic':
    default:
      return 0.5 - 0.5 * math.cos(math.pi * t);
  }
}

double _cubicBezierEase(
  double progress, {
  required double customX1,
  required double customY1,
  required double customX2,
  required double customY2,
}) {
  final x1 = customX1.clamp(0.0, 1.0).toDouble();
  final x2 = customX2.clamp(0.0, 1.0).toDouble();
  final y1 = customY1.clamp(-0.25, 1.25).toDouble();
  final y2 = customY2.clamp(-0.25, 1.25).toDouble();

  double component(double t, double p1, double p2) {
    final inv = 1 - t;
    return 3 * inv * inv * t * p1 + 3 * inv * t * t * p2 + t * t * t;
  }

  var low = 0.0;
  var high = 1.0;
  var parameter = progress.clamp(0.0, 1.0).toDouble();
  for (var i = 0; i < 14; i++) {
    parameter = (low + high) * 0.5;
    final x = component(parameter, x1, x2);
    if (x < progress) {
      low = parameter;
    } else {
      high = parameter;
    }
  }
  return component(parameter, y1, y2);
}
