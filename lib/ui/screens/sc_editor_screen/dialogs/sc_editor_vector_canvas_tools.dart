part of '../sc_editor_screen.dart';

mixin _ScVectorCanvasToolsMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  Widget _vectorToolChip(
    _ScVectorEditorTool tool,
    String label,
    IconData icon,
  ) {
    final selected = _tool == tool;
    return Expanded(
      child: Material(
        color: selected ? widget.theme.textPrimary : widget.theme.bg,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => setState(() => _tool = tool),
          child: Container(
            height: 39,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: selected
                    ? widget.theme.textPrimary
                    : widget.theme.border,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? widget.theme.bg
                      : widget.theme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? widget.theme.bg
                        : widget.theme.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget _vectorToolAction(
    IconData icon,
    String tooltip,
    VoidCallback? onPressed,
  ) => Tooltip(
    message: tooltip,
    child: Material(
      color: widget.theme.bg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: widget.theme.border),
          ),
          child: Icon(
            icon,
            size: 18,
            color: onPressed == null
                ? widget.theme.border
                : widget.theme.textSecondary,
          ),
        ),
      ),
    ),
  );

  @override
  Widget _buildVectorCanvas() {
    return Expanded(
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return Container(
                decoration: BoxDecoration(
                  color: widget.theme.bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: widget.theme.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _onTapUp(details, size),
                  onPanStart: (details) => _onPanStart(details, size),
                  onPanUpdate: (details) => _onPanUpdate(details, size),
                  onPanEnd: _onPanEnd,
                  child: CustomPaint(
                    painter: _ScVectorShapePainter(
                      nodes: _nodes,
                      color: _color,
                      closed: _closed,
                      selectedNode: _selectedNode,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
