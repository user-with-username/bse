import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

class ScVectorNode {
  final Offset anchor;
  final Offset? incoming;
  final Offset? outgoing;

  const ScVectorNode({required this.anchor, this.incoming, this.outgoing});

  ScVectorNode copyWith({Offset? anchor, Offset? incoming, Offset? outgoing}) =>
      ScVectorNode(
        anchor: anchor ?? this.anchor,
        incoming: incoming ?? this.incoming,
        outgoing: outgoing ?? this.outgoing,
      );

  Map<String, Object?> toJson() => {
    'x': anchor.dx,
    'y': anchor.dy,
    if (incoming != null) 'inX': incoming!.dx,
    if (incoming != null) 'inY': incoming!.dy,
    if (outgoing != null) 'outX': outgoing!.dx,
    if (outgoing != null) 'outY': outgoing!.dy,
  };

  factory ScVectorNode.fromJson(Map<String, Object?> json) {
    final anchor = Offset(_number(json['x']), _number(json['y']));
    final incoming = json.containsKey('inX') && json.containsKey('inY')
        ? Offset(_number(json['inX']), _number(json['inY']))
        : null;
    final outgoing = json.containsKey('outX') && json.containsKey('outY')
        ? Offset(_number(json['outX']), _number(json['outY']))
        : null;
    return ScVectorNode(anchor: anchor, incoming: incoming, outgoing: outgoing);
  }
}

class ScVectorShapeData {
  final String name;
  final int color;
  final List<ScVectorNode> nodes;
  final bool closed;

  const ScVectorShapeData({
    required this.name,
    required this.color,
    required this.nodes,
    this.closed = true,
  });

  ScVectorShapeData copyWith({
    String? name,
    int? color,
    List<ScVectorNode>? nodes,
    bool? closed,
  }) => ScVectorShapeData(
    name: name ?? this.name,
    color: color ?? this.color,
    nodes: nodes ?? this.nodes,
    closed: closed ?? this.closed,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'color': color,
    'closed': closed,
    'nodes': nodes.map((node) => node.toJson()).toList(),
  };

  factory ScVectorShapeData.fromJson(Map<String, Object?> json) {
    final rawNodes = json['nodes'];
    if (rawNodes is! List)
      throw const FormatException('Vector nodes are missing');
    return ScVectorShapeData(
      name: json['name'] is String ? json['name'] as String : 'Vector Shape',
      color: json['color'] is num ? (json['color'] as num).toInt() : 0xFF202020,
      closed: json['closed'] is bool ? json['closed'] as bool : true,
      nodes: rawNodes
          .whereType<Map>()
          .map((node) => ScVectorNode.fromJson(Map<String, Object?>.from(node)))
          .toList(growable: false),
    );
  }

  Float32List triangulatedVertices() {
    if (!closed || nodes.length < 3) {
      throw const FormatException(
        'A filled vector shape needs a closed contour with at least three nodes',
      );
    }
    if (nodes.length > 64) {
      throw const FormatException(
        'A vector shape can contain at most 64 anchor nodes',
      );
    }

    final polygon = _flatten();
    final triangles = _earClip(polygon);
    final polygonArea = _signedArea(polygon).abs();
    var triangleArea = 0.0;
    for (final triangle in triangles) {
      final a = polygon[triangle[0]];
      final b = polygon[triangle[1]];
      final c = polygon[triangle[2]];
      triangleArea += _cross(a, b, c).abs() * 0.5;

      final samples = <Offset>[
        Offset((a.dx + b.dx + c.dx) / 3, (a.dy + b.dy + c.dy) / 3),
        Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2),
        Offset((b.dx + c.dx) / 2, (b.dy + c.dy) / 2),
        Offset((c.dx + a.dx) / 2, (c.dy + a.dy) / 2),
      ];
      if (samples.any((point) => !_pointInPolygon(point, polygon))) {
        throw const FormatException(
          'Vector contour triangulation escaped the shape bounds',
        );
      }
    }

    final areaTolerance = math.max(0.01, polygonArea * 0.00005);
    if (triangles.length != polygon.length - 2 ||
        (triangleArea - polygonArea).abs() > areaTolerance) {
      throw const FormatException(
        'Vector contour could not be triangulated without gaps',
      );
    }
    final values = <double>[];
    for (final triangle in triangles) {
      for (final index in triangle) {
        final point = polygon[index];

        values
          ..add(point.dx)
          ..add(point.dy);
      }
    }
    return Float32List.fromList(values);
  }

  List<Offset> _flatten() {
    final result = <Offset>[];
    var curvedSegments = 0;
    for (var i = 0; i < nodes.length; i++) {
      final current = nodes[i];
      final next = nodes[(i + 1) % nodes.length];
      if ((current.outgoing != null &&
              (current.outgoing! - current.anchor).distanceSquared > 0.01) ||
          (next.incoming != null &&
              (next.incoming! - next.anchor).distanceSquared > 0.01)) {
        curvedSegments++;
      }
    }

    final maxCurveSteps = curvedSegments == 0
        ? 24
        : math.min(
            24,
            math.max(
              3,
              ((384 - nodes.length + curvedSegments) / curvedSegments).floor(),
            ),
          );

    for (var i = 0; i < nodes.length; i++) {
      final current = nodes[i];
      final next = nodes[(i + 1) % nodes.length];
      if (i == 0) result.add(current.anchor);

      final c1 = current.outgoing ?? current.anchor;
      final c2 = next.incoming ?? next.anchor;
      final curved =
          (c1 - current.anchor).distanceSquared > 0.01 ||
          (c2 - next.anchor).distanceSquared > 0.01;
      final approximateLength =
          (c1 - current.anchor).distance +
          (c2 - c1).distance +
          (next.anchor - c2).distance;
      final steps = curved
          ? (approximateLength / 12).ceil().clamp(3, maxCurveSteps).toInt()
          : 1;
      for (var step = 1; step <= steps; step++) {
        final t = step / steps;
        final u = 1 - t;
        final point =
            current.anchor * (u * u * u) +
            c1 * (3 * u * u * t) +
            c2 * (3 * u * t * t) +
            next.anchor * (t * t * t);
        if (i == nodes.length - 1 && step == steps) continue;
        result.add(point);
      }
    }

    var changed = true;
    while (changed && result.length > 3) {
      changed = false;
      for (var i = 0; i < result.length; i++) {
        final a = result[(i - 1 + result.length) % result.length];
        final b = result[i];
        final c = result[(i + 1) % result.length];
        final ab = b - a;
        final bc = c - b;
        final forwardCollinear = (ab.dx * bc.dx + ab.dy * bc.dy) >= -0.0001;
        if ((b - a).distanceSquared < 0.0001 ||
            (_cross(a, b, c).abs() < 0.0001 && forwardCollinear)) {
          result.removeAt(i);
          changed = true;
          break;
        }
      }
    }
    if (result.length < 3)
      throw const FormatException('Vector contour is too small');
    return result;
  }

  List<List<int>> _earClip(List<Offset> points) {
    if (_hasSelfIntersection(points)) {
      throw const FormatException('Vector contour intersects itself');
    }
    final indices = List<int>.generate(points.length, (index) => index);
    var area = 0.0;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      area += a.dx * b.dy - b.dx * a.dy;
    }
    if (area.abs() < 0.001)
      throw const FormatException('Vector contour has no area');
    if (area < 0) indices.setAll(0, indices.reversed.toList());

    final triangles = <List<int>>[];
    var guard = points.length * points.length;
    while (indices.length > 3 && guard-- > 0) {
      var clipped = false;
      for (var i = 0; i < indices.length; i++) {
        final prev = indices[(i - 1 + indices.length) % indices.length];
        final current = indices[i];
        final next = indices[(i + 1) % indices.length];
        final a = points[prev];
        final b = points[current];
        final c = points[next];
        if (_cross(a, b, c) <= 0.00001) continue;
        if (!_isValidDiagonal(points, indices, prev, next)) continue;

        var containsPoint = false;
        for (final candidate in indices) {
          if (candidate == prev || candidate == current || candidate == next)
            continue;
          if (_insideTriangle(points[candidate], a, b, c)) {
            containsPoint = true;
            break;
          }
        }
        if (containsPoint) continue;

        triangles.add([prev, current, next]);
        indices.removeAt(i);
        clipped = true;
        break;
      }
      if (!clipped) {
        throw const FormatException(
          'Contour intersects itself or cannot be triangulated',
        );
      }
    }
    if (indices.length == 3) triangles.add(indices.toList(growable: false));
    if (triangles.isEmpty)
      throw const FormatException('Vector contour could not be triangulated');
    return triangles;
  }

  static bool _isValidDiagonal(
    List<Offset> points,
    List<int> polygonIndices,
    int fromIndex,
    int toIndex,
  ) {
    final a = points[fromIndex];
    final b = points[toIndex];
    for (var i = 0; i < polygonIndices.length; i++) {
      final edgeAIndex = polygonIndices[i];
      final edgeBIndex = polygonIndices[(i + 1) % polygonIndices.length];
      if (edgeAIndex == fromIndex ||
          edgeBIndex == fromIndex ||
          edgeAIndex == toIndex ||
          edgeBIndex == toIndex) {
        continue;
      }
      if (_segmentsIntersect(a, b, points[edgeAIndex], points[edgeBIndex])) {
        return false;
      }
    }
    final midpoint = Offset((a.dx + b.dx) * 0.5, (a.dy + b.dy) * 0.5);
    return _pointInIndexedPolygon(midpoint, points, polygonIndices);
  }

  static bool _pointInPolygon(Offset point, List<Offset> polygon) {
    return _pointInIndexedPolygon(
      point,
      polygon,
      List<int>.generate(polygon.length, (index) => index),
    );
  }

  static bool _pointInIndexedPolygon(
    Offset point,
    List<Offset> points,
    List<int> indices,
  ) {
    var inside = false;
    const epsilon = 0.0001;
    var previous = indices.length - 1;
    for (var current = 0; current < indices.length; current++) {
      final a = points[indices[previous]];
      final b = points[indices[current]];
      final cross = _cross(a, b, point);
      final onSegment =
          cross.abs() <= epsilon &&
          point.dx >= math.min(a.dx, b.dx) - epsilon &&
          point.dx <= math.max(a.dx, b.dx) + epsilon &&
          point.dy >= math.min(a.dy, b.dy) - epsilon &&
          point.dy <= math.max(a.dy, b.dy) + epsilon;
      if (onSegment) return true;
      final crossesRay = (a.dy > point.dy) != (b.dy > point.dy);
      if (crossesRay) {
        final crossingX =
            a.dx + (point.dy - a.dy) * (b.dx - a.dx) / (b.dy - a.dy);
        if (point.dx < crossingX) inside = !inside;
      }
      previous = current;
    }
    return inside;
  }

  static double _cross(Offset a, Offset b, Offset c) =>
      (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);

  static double _signedArea(List<Offset> points) {
    var area = 0.0;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      area += a.dx * b.dy - b.dx * a.dy;
    }
    return area * 0.5;
  }

  static bool _insideTriangle(Offset p, Offset a, Offset b, Offset c) {
    final ab = _cross(a, b, p);
    final bc = _cross(b, c, p);
    final ca = _cross(c, a, p);

    const epsilon = 0.000001;
    return ab >= -epsilon && bc >= -epsilon && ca >= -epsilon;
  }

  static bool _hasSelfIntersection(List<Offset> points) {
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      final b = points[(i + 1) % points.length];
      for (var j = i + 1; j < points.length; j++) {
        final adjacent =
            j == i || j == i + 1 || (i == 0 && j == points.length - 1);
        if (adjacent) continue;
        final c = points[j];
        final d = points[(j + 1) % points.length];
        if (_segmentsIntersect(a, b, c, d)) return true;
      }
    }
    return false;
  }

  static bool _segmentsIntersect(Offset a, Offset b, Offset c, Offset d) {
    const epsilon = 0.0001;
    final o1 = _cross(a, b, c);
    final o2 = _cross(a, b, d);
    final o3 = _cross(c, d, a);
    final o4 = _cross(c, d, b);
    if (((o1 > epsilon && o2 < -epsilon) || (o1 < -epsilon && o2 > epsilon)) &&
        ((o3 > epsilon && o4 < -epsilon) || (o3 < -epsilon && o4 > epsilon))) {
      return true;
    }
    bool onSegment(Offset p, Offset q, Offset r) =>
        q.dx >= math.min(p.dx, r.dx) - epsilon &&
        q.dx <= math.max(p.dx, r.dx) + epsilon &&
        q.dy >= math.min(p.dy, r.dy) - epsilon &&
        q.dy <= math.max(p.dy, r.dy) + epsilon;
    if (o1.abs() <= epsilon && onSegment(a, c, b)) return true;
    if (o2.abs() <= epsilon && onSegment(a, d, b)) return true;
    if (o3.abs() <= epsilon && onSegment(c, a, d)) return true;
    if (o4.abs() <= epsilon && onSegment(c, b, d)) return true;
    return false;
  }
}

double _number(Object? value) => value is num ? value.toDouble() : 0.0;
