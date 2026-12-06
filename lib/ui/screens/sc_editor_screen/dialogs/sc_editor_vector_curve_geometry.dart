part of '../sc_editor_screen.dart';

mixin _ScVectorCurveGeometryMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  Offset _pointFromLocal(Offset local, Size size) {
    final usableWidth = (size.width - _scVectorCanvasInset * 2).clamp(
      1.0,
      double.infinity,
    );
    final usableHeight = (size.height - _scVectorCanvasInset * 2).clamp(
      1.0,
      double.infinity,
    );
    return Offset(
      ((local.dx - _scVectorCanvasInset) / usableWidth * _scVectorDesignSize)
          .clamp(0, _scVectorDesignSize)
          .toDouble(),
      ((local.dy - _scVectorCanvasInset) / usableHeight * _scVectorDesignSize)
          .clamp(0, _scVectorDesignSize)
          .toDouble(),
    );
  }

  @override
  void _addNode(Offset point) {
    if (_closed || _nodes.length >= 64) return;
    setState(() {
      _nodes.add(ScVectorNode(anchor: point));
      _selectedNode = _nodes.length - 1;
      _validationError = null;
    });
  }

  @override
  (int, _ScVectorDragTarget)? _hitTestNode(Offset point) {
    const threshold = 26.0;
    var bestDistance = threshold;
    (int, _ScVectorDragTarget)? best;
    for (var i = 0; i < _nodes.length; i++) {
      final node = _nodes[i];
      final targets = <(Offset?, _ScVectorDragTarget)>[
        (node.incoming, _ScVectorDragTarget.incoming),
        (node.outgoing, _ScVectorDragTarget.outgoing),
        (node.anchor, _ScVectorDragTarget.anchor),
      ];
      for (final target in targets) {
        final position = target.$1;
        if (position == null) continue;
        final distance = (position - point).distance;
        if (distance < bestDistance) {
          bestDistance = distance;
          best = (i, target.$2);
        }
      }
    }
    return best;
  }

  Offset _cubicPoint(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    final u = 1 - t;
    return p0 * (u * u * u) +
        p1 * (3 * u * u * t) +
        p2 * (3 * u * t * t) +
        p3 * (t * t * t);
  }

  Offset _lerpPoint(Offset a, Offset b, double t) => a + (b - a) * t;

  @override
  void _insertNodeOnNearestSegment(Offset point) {
    if (_nodes.length < 2 || _nodes.length >= 64) return;
    const samples = 32;
    const maxDistance = 22.0;
    final segmentCount = _closed ? _nodes.length : _nodes.length - 1;
    var bestDistance = maxDistance;
    var bestSegment = -1;
    var bestT = 0.0;

    for (var i = 0; i < segmentCount; i++) {
      final start = _nodes[i];
      final end = _nodes[(i + 1) % _nodes.length];
      final p0 = start.anchor;
      final p1 = start.outgoing ?? p0;
      final p2 = end.incoming ?? end.anchor;
      final p3 = end.anchor;
      for (var step = 1; step < samples; step++) {
        final t = step / samples;
        final candidate = _cubicPoint(p0, p1, p2, p3, t);
        final distance = (candidate - point).distance;
        if (distance < bestDistance) {
          bestDistance = distance;
          bestSegment = i;
          bestT = t;
        }
      }
    }
    if (bestSegment < 0) return;

    final startIndex = bestSegment;
    final endIndex = (bestSegment + 1) % _nodes.length;
    final start = _nodes[startIndex];
    final end = _nodes[endIndex];
    final p0 = start.anchor;
    final p1 = start.outgoing ?? p0;
    final p2 = end.incoming ?? end.anchor;
    final p3 = end.anchor;
    final q0 = _lerpPoint(p0, p1, bestT);
    final q1 = _lerpPoint(p1, p2, bestT);
    final q2 = _lerpPoint(p2, p3, bestT);
    final r0 = _lerpPoint(q0, q1, bestT);
    final r1 = _lerpPoint(q1, q2, bestT);
    final anchor = _lerpPoint(r0, r1, bestT);

    setState(() {
      _nodes[startIndex] = start.copyWith(outgoing: q0);
      _nodes[endIndex] = end.copyWith(incoming: q2);
      final insertIndex = startIndex + 1;
      _nodes.insert(
        insertIndex,
        ScVectorNode(anchor: anchor, incoming: r0, outgoing: r1),
      );
      _selectedNode = insertIndex;
      _validationError = null;
    });
  }
}
