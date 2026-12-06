part of '../sc_editor_screen.dart';

mixin _ScVectorShapeStateFieldsMixin on State<_ScVectorShapeEditorDialog> {
  late final TextEditingController _nameController;

  late List<ScVectorNode> _nodes;

  late Color _color;

  late bool _closed;

  _ScVectorEditorTool _tool = _ScVectorEditorTool.pen;

  int? _selectedNode;

  _ScVectorDragTarget? _dragTarget;

  int? _dragNode;

  Offset? _lastDragPoint;

  String? _validationError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialShape.name);
    _nodes = List<ScVectorNode>.of(widget.initialShape.nodes);
    _color = Color(widget.initialShape.color);
    _closed = widget.initialShape.closed;
    if (_nodes.isNotEmpty) {
      _tool = _ScVectorEditorTool.node;
      _selectedNode = 0;
    }
  }
}
