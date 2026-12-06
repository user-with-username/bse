part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineToolbarMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildTimelineToolbar(TextEditingController frameLabelController) {
    final hasSelection = _selectedTimelineFrames.isNotEmpty;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.timeline, size: 18, color: widget.theme.textSecondary),
          const SizedBox(width: 7),
          if (hasSelection) ...[
            Tooltip(
              message: tr(
                'sc_selectedFrames',
                args: [_selectedTimelineFrames.length.toString()],
              ),
              child: Text(
                '${_selectedTimelineFrames.length}/$_frameCount',
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: tr('sc_copyFrames'),
              visualDensity: VisualDensity.compact,
              onPressed: _copySelectedTimelineFrames,
              icon: Icon(
                Icons.copy_outlined,
                size: 18,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_duplicateSelectedFrames'),
              visualDensity: VisualDensity.compact,
              onPressed: _duplicateSelectedTimelineFrames,
              icon: Icon(
                Icons.library_add_outlined,
                size: 18,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_deleteSelectedFrames'),
              visualDensity: VisualDensity.compact,
              onPressed: _frameCount <= 1
                  ? null
                  : _deleteSelectedTimelineFrames,
              icon: Icon(
                Icons.delete_outline,
                size: 18,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_selectAllFrames'),
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() {
                _frameSelectionMode = true;
                _selectedTimelineFrames
                  ..clear()
                  ..addAll(List<int>.generate(_frameCount, (index) => index));
                _frameSelectionAnchor = _frameCount > 0 ? 0 : null;
              }),
              icon: Icon(
                Icons.done_all,
                size: 19,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_selectedFrameActions'),
              visualDensity: VisualDensity.compact,
              onPressed: _showTimelineSelectionActions,
              icon: Icon(
                Icons.more_horiz,
                size: 20,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_clearFrameSelection'),
              visualDensity: VisualDensity.compact,
              onPressed: _clearTimelineFrameSelection,
              icon: Icon(
                Icons.close,
                size: 18,
                color: widget.theme.textSecondary,
              ),
            ),
          ] else ...[
            const Spacer(),
            IconButton(
              tooltip: tr('sc_addBlankFrame'),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                if (!mounted || _document == null) return;
                _addFrame();
                frameLabelController.text = _document!.frameLabel(
                  _clipIndex,
                  _frameIndex,
                );
              },
              icon: Icon(
                Icons.add_box_outlined,
                size: 19,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_duplicateFrame'),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                if (!mounted || _document == null) return;
                _duplicateFrame();
                frameLabelController.text = _document!.frameLabel(
                  _clipIndex,
                  _frameIndex,
                );
              },
              icon: Icon(
                Icons.copy_outlined,
                size: 18,
                color: widget.theme.textSecondary,
              ),
            ),
            IconButton(
              tooltip: tr('sc_deleteFrame'),
              visualDensity: VisualDensity.compact,
              onPressed: _frameCount <= 1
                  ? null
                  : () {
                      if (!mounted || _document == null) return;
                      _deleteFrame();
                      frameLabelController.text = _document!.frameLabel(
                        _clipIndex,
                        _frameIndex,
                      );
                    },
              icon: Icon(
                Icons.delete_outline,
                size: 18,
                color: widget.theme.textSecondary,
              ),
            ),
            if (_selectedLayer != null && _frameCount > 0)
              IconButton(
                tooltip: tr('sc_tween'),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _setActiveDockPanel(null);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) unawaited(_showTweenSheet());
                  });
                },
                icon: Icon(
                  Icons.auto_awesome_motion,
                  size: 19,
                  color: widget.theme.textSecondary,
                ),
              ),
            if (_frameCount > 1)
              IconButton(
                tooltip: (_playing || _pendingPreviewPlayback)
                    ? tr('sc_stop')
                    : tr('sc_previewAnimation'),
                visualDensity: VisualDensity.compact,
                onPressed: _togglePlayback,
                icon: Icon(
                  (_playing || _pendingPreviewPlayback)
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline,
                  size: 21,
                  color: widget.theme.textSecondary,
                ),
              ),
            IconButton(
              tooltip: tr(
                _frameSelectionMode
                    ? 'sc_exitFrameSelection'
                    : 'sc_selectFrames',
              ),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                if (_frameSelectionMode) {
                  _clearTimelineFrameSelection();
                } else {
                  setState(() => _frameSelectionMode = true);
                  showEditorSnackBar(tr('sc_frameSelectionHint'));
                }
              },
              icon: Icon(
                _frameSelectionMode ? Icons.check_box : Icons.select_all,
                size: 20,
                color: _frameSelectionMode
                    ? widget.theme.textPrimary
                    : widget.theme.textSecondary,
              ),
            ),
            if (_frameSelectionMode)
              IconButton(
                tooltip: tr('sc_selectAllFrames'),
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() {
                  _selectedTimelineFrames
                    ..clear()
                    ..addAll(List<int>.generate(_frameCount, (index) => index));
                  _frameSelectionAnchor = _frameCount > 0 ? 0 : null;
                }),
                icon: Icon(
                  Icons.done_all,
                  size: 19,
                  color: widget.theme.textSecondary,
                ),
              ),
          ],
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
