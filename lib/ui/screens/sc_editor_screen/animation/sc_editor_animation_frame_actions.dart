part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationFrameActionsMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _showFrameActions(int frame) async {
    if (!mounted || frame < 0 || frame >= _frameCount) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: widget.theme.surface,
      sheetAnimationStyle: AnimationStyle.noAnimation,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 4,
              decoration: BoxDecoration(
                color: widget.theme.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${tr('sc_animationFrameActions')} · ${frame + 1}',
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.flag_outlined,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_animationSetStartAtFrame'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 12),
              ),
              onTap: () => Navigator.pop(sheetContext, 'start'),
            ),
            ListTile(
              dense: true,
              leading: Icon(Icons.flag, color: widget.theme.textSecondary),
              title: Text(
                tr('sc_animationSetEndAtFrame'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 12),
              ),
              onTap: () => Navigator.pop(sheetContext, 'end'),
            ),
            Divider(height: 1, color: widget.theme.border),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.copy_outlined,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_duplicateFrame'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 12),
              ),
              onTap: () => Navigator.pop(sheetContext, 'duplicate'),
            ),
            ListTile(
              dense: true,
              enabled: _frameCount > 1,
              leading: Icon(
                Icons.delete_outline,
                color: _frameCount > 1
                    ? Colors.red
                    : widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_deleteFrame'),
                style: TextStyle(
                  color: _frameCount > 1
                      ? Colors.red
                      : widget.theme.textSecondary,
                  fontSize: 12,
                ),
              ),
              onTap: _frameCount > 1
                  ? () => Navigator.pop(sheetContext, 'delete')
                  : null,
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    if (action == 'start' || action == 'end') {
      _setAnimationPose(start: action == 'start', frame: frame);
      return;
    }

    final document = _document;
    if (document == null || frame >= document.currentFrameCount(_clipIndex))
      return;
    setState(() {
      _frameIndex = frame;
      _transform = _selectedLayer == null
          ? null
          : document.layerTransform(_clipIndex, frame, _selectedLayer!);
      _alpha = _selectedLayer == null
          ? 100.0
          : (document.layerAlpha(_clipIndex, frame, _selectedLayer!) ?? 100.0);
    });
    if (action == 'duplicate') {
      _duplicateFrame();
    } else if (action == 'delete' && _frameCount > 1) {
      _deleteFrame();
    }
  }

  @override
  Widget _animationFooterButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool emphasized = false,
    bool enabled = true,
    Color? iconColor,
  }) {
    final foreground = emphasized && enabled
        ? widget.theme.bg
        : widget.theme.textPrimary;
    return Material(
      color: emphasized && enabled
          ? widget.theme.textPrimary
          : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(7),
        child: SizedBox(
          height: 32,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: enabled
                    ? (iconColor ?? foreground)
                    : widget.theme.textSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled ? foreground : widget.theme.textSecondary,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void _applyAnimationScalePreset(double xFactor, double yFactor) {
    final transform = _transform;
    if (transform == null) return;
    _updateScaleRotation(
      scaleX: transform.scaleX * xFactor,
      scaleY: transform.scaleY * yFactor,
    );
  }
}
