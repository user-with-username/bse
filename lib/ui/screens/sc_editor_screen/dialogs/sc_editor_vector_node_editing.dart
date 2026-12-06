part of '../sc_editor_screen.dart';

mixin _ScVectorNodeEditingMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  bool get _canToggleSelectedNodeCurve {
    final index = _selectedNode;
    if (index == null ||
        index < 0 ||
        index >= _nodes.length ||
        _nodes.length < 3)
      return false;
    final node = _nodes[index];
    if (node.incoming != null || node.outgoing != null) return true;
    return (_closed || index > 0) && (_closed || index < _nodes.length - 1);
  }

  @override
  void _toggleSelectedNodeCurve() {
    final index = _selectedNode;
    if (!_canToggleSelectedNodeCurve || index == null) return;
    final node = _nodes[index];
    setState(() {
      if (node.incoming != null || node.outgoing != null) {
        _nodes[index] = ScVectorNode(anchor: node.anchor);
      } else {
        final hasPrevious = _closed || index > 0;
        final hasNext = _closed || index < _nodes.length - 1;
        if (!hasPrevious || !hasNext) return;
        final previous =
            _nodes[(index - 1 + _nodes.length) % _nodes.length].anchor;
        final next = _nodes[(index + 1) % _nodes.length].anchor;
        final tangent = next - previous;
        final length = tangent.distance;
        if (length < 0.001) return;
        final handleLength = (length / 6).clamp(12.0, 40.0).toDouble();
        final handle = tangent / length * handleLength;
        _nodes[index] = node.copyWith(
          incoming: node.anchor - handle,
          outgoing: node.anchor + handle,
        );
      }
      _validationError = null;
    });
  }

  @override
  void _onTapUp(TapUpDetails details, Size size) {
    final point = _pointFromLocal(details.localPosition, size);
    if (_tool == _ScVectorEditorTool.pen) {
      _addNode(point);
    } else {
      final hit = _hitTestNode(point);
      if (hit == null) {
        _insertNodeOnNearestSegment(point);
      } else {
        setState(() {
          _selectedNode = hit.$1;
          _validationError = null;
        });
      }
    }
  }

  @override
  void _onPanStart(DragStartDetails details, Size size) {
    final point = _pointFromLocal(details.localPosition, size);
    if (_tool == _ScVectorEditorTool.pen) {
      if (_closed || _nodes.length >= 64) return;
      setState(() {
        _nodes.add(ScVectorNode(anchor: point));
        _selectedNode = _nodes.length - 1;
        _dragNode = _selectedNode;
        _dragTarget = _ScVectorDragTarget.newHandle;
        _lastDragPoint = point;
        _validationError = null;
      });
      return;
    }

    final hit = _hitTestNode(point);
    setState(() {
      _selectedNode = hit?.$1;
      _dragNode = hit?.$1;
      _dragTarget = hit?.$2;
      _lastDragPoint = point;
    });
  }

  @override
  void _onPanUpdate(DragUpdateDetails details, Size size) {
    final index = _dragNode;
    final target = _dragTarget;
    final previous = _lastDragPoint;
    if (index == null || target == null || index < 0 || index >= _nodes.length)
      return;
    final point = _pointFromLocal(details.localPosition, size);
    final delta = previous == null ? Offset.zero : point - previous;
    setState(() {
      final node = _nodes[index];
      switch (target) {
        case _ScVectorDragTarget.newHandle:
          final outgoing = point;
          final incoming = node.anchor - (outgoing - node.anchor);
          _nodes[index] = node.copyWith(outgoing: outgoing, incoming: incoming);
          break;
        case _ScVectorDragTarget.anchor:
          _nodes[index] = node.copyWith(
            anchor: point,
            incoming: node.incoming == null ? null : node.incoming! + delta,
            outgoing: node.outgoing == null ? null : node.outgoing! + delta,
          );
          break;
        case _ScVectorDragTarget.incoming:
          final incoming = point;
          final outgoing = node.outgoing == null
              ? null
              : node.anchor - (incoming - node.anchor);
          _nodes[index] = node.copyWith(incoming: incoming, outgoing: outgoing);
          break;
        case _ScVectorDragTarget.outgoing:
          final outgoing = point;
          final incoming = node.incoming == null
              ? null
              : node.anchor - (outgoing - node.anchor);
          _nodes[index] = node.copyWith(outgoing: outgoing, incoming: incoming);
          break;
      }
      _lastDragPoint = point;
      _validationError = null;
    });
  }

  @override
  void _onPanEnd(DragEndDetails details) {
    _dragNode = null;
    _dragTarget = null;
    _lastDragPoint = null;
  }
}
