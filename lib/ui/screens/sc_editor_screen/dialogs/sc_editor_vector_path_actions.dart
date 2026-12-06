part of '../sc_editor_screen.dart';

mixin _ScVectorPathActionsMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  void _deleteSelectedNode() {
    final index = _selectedNode;
    if (index == null || index < 0 || index >= _nodes.length) return;
    setState(() {
      _nodes.removeAt(index);
      _selectedNode = _nodes.isEmpty
          ? null
          : (index - 1).clamp(0, _nodes.length - 1).toInt();
      if (_nodes.length < 3) _closed = false;
      _validationError = null;
    });
  }

  @override
  void _toggleClosed() {
    setState(() {
      _closed = !_closed;
      _validationError = null;
    });
  }

  @override
  void _finish() {
    final data = ScVectorShapeData(
      name: _nameController.text.trim().isEmpty
          ? widget.initialShape.name
          : _nameController.text.trim(),
      color: _color.toARGB32(),
      nodes: List<ScVectorNode>.unmodifiable(_nodes),
      closed: _closed,
    );
    try {
      data.triangulatedVertices();
      Navigator.of(context).pop(data);
    } catch (_) {
      setState(() => _validationError = widget.invalidHint);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
