part of '../sc_editor_screen.dart';

mixin _ScVectorEditorFooterMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  Widget _buildVectorPalette() {
    return Row(
      children: [
        Text(
          widget.fillLabel,
          style: TextStyle(color: widget.theme.textSecondary, fontSize: 11),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final color in _scVectorPalette)
                GestureDetector(
                  onTap: () => setState(() => _color = color),
                  child: Container(
                    width: 23,
                    height: 23,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color.toARGB32() == color.toARGB32()
                            ? widget.theme.textPrimary
                            : widget.theme.border,
                        width: _color.toARGB32() == color.toARGB32() ? 2 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget _buildVectorValidationInfo() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.hint,
                style: TextStyle(
                  color: widget.theme.textSecondary,
                  fontSize: 10,
                ),
              ),
            ),
            Text(
              '${_nodes.length}/64',
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 10),
            ),
          ],
        ),
        if (_validationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _validationError!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 11),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget _buildVectorFooterButtons(bool canClose, bool canSave) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _nodes.isEmpty
                ? null
                : () => setState(() {
                    _nodes.clear();
                    _closed = false;
                    _selectedNode = null;
                    _validationError = null;
                  }),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: Text(
              widget.clearLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: widget.theme.textSecondary,
              side: BorderSide(color: widget.theme.border),
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: OutlinedButton(
            onPressed: canClose ? _toggleClosed : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: widget.theme.textPrimary,
              side: BorderSide(color: widget.theme.border),
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: Text(
              _closed ? widget.openPathLabel : widget.closePathLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: FilledButton.icon(
            onPressed: canSave ? _finish : null,
            icon: const Icon(Icons.check, size: 16),
            label: Text(
              widget.createLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: widget.theme.textPrimary,
              foregroundColor: widget.theme.bg,
              disabledBackgroundColor: widget.theme.border,
              disabledForegroundColor: widget.theme.textSecondary,
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
