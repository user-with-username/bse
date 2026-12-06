part of '../sc_editor_screen.dart';

mixin _ScVectorShapeStateHeaderMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  Widget _buildVectorHeader() => Column(
    children: [
      Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: widget.theme.bg,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: widget.theme.border),
            ),
            child: Icon(
              Icons.polyline_outlined,
              size: 19,
              color: widget.theme.textPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${_nodes.length} / 64',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.theme.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          _vectorToolAction(
            Icons.close,
            widget.cancelLabel,
            () => Navigator.of(context).pop(),
          ),
        ],
      ),
      TextField(
        controller: _nameController,
        maxLength: 80,
        style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
        decoration: InputDecoration(
          labelText: widget.nameLabel,
          counterText: '',
          isDense: true,
          filled: true,
          fillColor: widget.theme.bg,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: widget.theme.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: widget.theme.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: widget.theme.textPrimary, width: 1.2),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          _vectorToolChip(
            _ScVectorEditorTool.pen,
            widget.penLabel,
            Icons.edit_outlined,
          ),
          const SizedBox(width: 7),
          _vectorToolChip(
            _ScVectorEditorTool.node,
            widget.nodeLabel,
            Icons.tune,
          ),
          const SizedBox(width: 7),
          _vectorToolAction(
            Icons.gesture,
            _selectedNode == null
                ? widget.makeCurveLabel
                : (_nodes[_selectedNode!].incoming != null ||
                          _nodes[_selectedNode!].outgoing != null
                      ? widget.makeCornerLabel
                      : widget.makeCurveLabel),
            _canToggleSelectedNodeCurve ? _toggleSelectedNodeCurve : null,
          ),
          const SizedBox(width: 6),
          _vectorToolAction(
            Icons.remove_circle_outline,
            widget.deleteNodeLabel,
            _selectedNode == null ? null : _deleteSelectedNode,
          ),
        ],
      ),
    ],
  );
}
