part of '../sc_editor_screen.dart';

mixin _ScEditorBottomDockMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildBottomDock() => Container(
    height: 64,
    decoration: BoxDecoration(
      color: widget.theme.bg,
      border: Border(top: BorderSide(color: widget.theme.border)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        _dockAction(
          icon: Icons.timeline,
          label: tr('sc_framesButton'),
          onTap: _showTimelineSheet,
          emphasized: _activeDockPanel == 'timeline',
        ),
        _dockAction(
          icon: Icons.add,
          label: tr('sc_add'),
          onTap: _showAddLayerSheet,
          emphasized: _activeDockPanel == 'add',
        ),
        if (_document != null && _selectedLayer != null)
          _dockAction(
            icon: _animationStudioOpen
                ? Icons.close
                : Icons.auto_awesome_motion,
            label: _animationStudioOpen
                ? tr('sc_animationClose')
                : tr('sc_animate'),
            onTap: () {
              if (_animationStudioOpen) {
                setState(() => _animationStudioOpen = false);
              } else {
                unawaited(_showAnimationStudio());
              }
            },
            emphasized: _animationStudioOpen,
          ),
        if (_document != null && _frameCount > 1)
          _dockAction(
            icon: (_playing || _pendingPreviewPlayback)
                ? Icons.stop_circle_outlined
                : Icons.play_circle_outline,
            label: (_playing || _pendingPreviewPlayback)
                ? tr('sc_stop')
                : tr('sc_preview'),

            onTap: _togglePlayback,
            emphasized: _playing || _pendingPreviewPlayback,
          ),
        _dockAction(
          icon: Icons.tune,
          label: tr('sc_properties'),
          onTap: _showPropertiesSheet,
          emphasized: _activeDockPanel == 'properties',
        ),
      ],
    ),
  );

  Widget _dockAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool emphasized = false,
    Color? iconColor,
  }) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 23,
              color:
                  iconColor ??
                  (emphasized
                      ? widget.theme.textPrimary
                      : widget.theme.textSecondary),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: emphasized
                    ? widget.theme.textPrimary
                    : widget.theme.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget _sheetHeader(String title) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.close, size: 22, color: widget.theme.textSecondary),
        ),
      ],
    ),
  );
}
