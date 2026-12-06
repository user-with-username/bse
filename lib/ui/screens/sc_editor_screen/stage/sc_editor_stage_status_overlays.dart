part of '../sc_editor_screen.dart';

mixin _ScEditorStageStatusOverlaysMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildStagePlaybackBadge() {
    return Positioned(
      top: 10,
      right: 10,
      child: Material(
        color: widget.theme.surface.withValues(alpha: 0.94),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: widget.theme.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _stopPlayback,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.stop, size: 15, color: widget.theme.textPrimary),
                const SizedBox(width: 4),
                Text(
                  tr('sc_stop'),
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 11,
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
  Widget _buildStageRenderOverlay() {
    final isPreloading = _clipPreloading && _clipPreloadFrameCount > 0;
    final progress = isPreloading
        ? (_clipPreloadFrame / _clipPreloadFrameCount)
              .clamp(0.0, 1.0)
              .toDouble()
        : null;
    return Positioned.fill(
      child: ColoredBox(
        color: widget.theme.bg.withValues(alpha: 0.32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 2.5,
                  color: widget.theme.textPrimary,
                ),
              ),
              if (isPreloading) ...[
                const SizedBox(height: 12),
                Text(
                  '${tr('sc_clipPreparing')}  $_clipPreloadFrame / $_clipPreloadFrameCount',
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget _buildStageDiagnosticsBadge() {
    return Positioned(
      left: 10,
      top: 10,
      child: Material(
        color: widget.theme.surface.withValues(alpha: 0.94),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: widget.theme.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => showEditorSnackBar(
            _stageDiagnostics.describe(language: widget.language),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 13,
                  color: widget.theme.textSecondary,
                ),
                const SizedBox(width: 5),
                Text(
                  _stageDiagnostics.fullyTransparent > 0
                      ? tr('sc_contentInvisible')
                      : tr('sc_partialPreview'),
                  style: TextStyle(
                    color: widget.theme.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
