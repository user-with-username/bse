part of '../sc_editor_screen.dart';

mixin _ScEditorStageSelectionOverlaysMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildStageSelectionHint() {
    return Positioned(
      left: 10,
      bottom: 10,
      child: Material(
        color: widget.theme.surface.withValues(alpha: 0.92),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: widget.theme.border),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_layersLoading) ...[
                SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: widget.theme.textSecondary,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                _layersLoading
                    ? tr('sc_loadingObjects')
                    : tr('sc_tapObjectToSelect'),
                style: TextStyle(
                  color: widget.theme.textSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget _buildStageSelectedObjectBadge() {
    return Positioned(
      left: 10,
      bottom: 10,
      child: Material(
        color: widget.theme.surface.withValues(alpha: 0.96),
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: widget.theme.textPrimary.withValues(alpha: 0.72),
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(9),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 9, right: 3),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  _layers[_selectedLayer!].name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Tooltip(
                message: tr('sc_holdObjectForActions'),
                child: Icon(
                  Icons.more_horiz,
                  size: 19,
                  color: widget.theme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget _buildStageFrameCounter() {
    return Positioned(
      right: 10,
      bottom: 10,
      child: Material(
        color: widget.theme.surface.withValues(alpha: 0.92),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: widget.theme.border),
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _showTimelineSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            child: Text(
              '${_frameIndex + 1} / $_frameCount',
              style: TextStyle(
                color: widget.theme.textSecondary,
                fontSize: 11,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
