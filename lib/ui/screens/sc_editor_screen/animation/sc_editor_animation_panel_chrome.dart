part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationPanelChromeMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildAnimationStudioHeader(String layerName) {
    return SizedBox(
      height: 36,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('sc_animationStudio'),
                    style: TextStyle(
                      color: widget.theme.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    layerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.theme.textSecondary,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            _animationTinyChoice(
              label: tr('sc_animationTracks'),
              selected: _animationTab == 0,
              onTap: () => setState(() => _animationTab = 0),
              icon: Icons.timeline,
            ),
            const SizedBox(width: 4),
            _animationTinyChoice(
              label: tr('sc_animationPose'),
              selected: _animationTab == 1,
              onTap: () => setState(() => _animationTab = 1),
              icon: Icons.transform,
            ),
            const SizedBox(width: 4),
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: () => setState(() => _animationStudioOpen = false),
              icon: Icon(
                Icons.close,
                size: 16,
                color: widget.theme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget _buildAnimationStudioFooter() {
    if (_animationTab != 0 && _animationTab != 1)
      return const SizedBox.shrink();
    return Container(
      height: 42,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: widget.theme.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: _animationTab == 0 && _selectedTimelineFrames.isNotEmpty
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    tr(
                      'sc_selectedFrames',
                      args: [_selectedTimelineFrames.length.toString()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.theme.textPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_cutFrames'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _cutSelectedTimelineFrames,
                  icon: Icon(
                    Icons.content_cut,
                    size: 17,
                    color: widget.theme.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_copyFrames'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _copySelectedTimelineFrames,
                  icon: Icon(
                    Icons.copy,
                    size: 17,
                    color: widget.theme.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_pasteFrames'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _frameClipboard.isEmpty
                      ? null
                      : _pasteCopiedTimelineFrames,
                  icon: Icon(
                    Icons.content_paste,
                    size: 17,
                    color: widget.theme.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_duplicateSelectedFrames'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _duplicateSelectedTimelineFrames,
                  icon: Icon(
                    Icons.library_add,
                    size: 17,
                    color: widget.theme.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_deleteSelectedFrames'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _deleteSelectedTimelineFrames,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 17,
                    color: Colors.redAccent,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_moreActions'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _showTimelineSelectionActions,
                  icon: Icon(
                    Icons.more_horiz,
                    size: 18,
                    color: widget.theme.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_clearFrameSelection'),
                  visualDensity: VisualDensity.compact,
                  onPressed: _clearTimelineFrameSelection,
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: widget.theme.textSecondary,
                  ),
                ),
              ],
            )
          : _animationTab == 0
          ? Row(
              children: [
                Expanded(
                  child: _animationFooterButton(
                    icon: Icons.add,
                    label: tr('sc_animationAddPose'),
                    onTap: _addAnimationPose,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _animationFooterButton(
                    icon: _recordTransforms
                        ? Icons.stop
                        : Icons.fiber_manual_record,
                    label: _recordTransforms
                        ? tr('sc_recordStop')
                        : tr('sc_recordMotion'),
                    onTap: _toggleTransformRecording,
                    iconColor: _recordTransforms
                        ? widget.theme.textPrimary
                        : widget.theme.textSecondary,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _animationFooterButton(
                    icon: Icons.auto_awesome_motion,
                    label: tr('sc_animationApplyTween'),
                    onTap: _createSelectedTween,
                    emphasized: false,
                    enabled: true,
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: tr('sc_deleteFrame'),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 30,
                  ),
                  onPressed: _frameCount > 1 ? _deleteFrame : null,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 17,
                    color: _frameCount > 1
                        ? widget.theme.textSecondary
                        : widget.theme.textSecondary.withValues(alpha: 0.35),
                  ),
                ),
                if (_frameCount > 1) ...[
                  const SizedBox(width: 1),
                  IconButton(
                    tooltip: (_playing || _pendingPreviewPlayback)
                        ? tr('sc_stop')
                        : tr('sc_previewAnimation'),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 30,
                    ),
                    onPressed: _togglePlayback,
                    icon: Icon(
                      (_playing || _pendingPreviewPlayback)
                          ? Icons.stop
                          : Icons.play_arrow,
                      size: 18,
                      color: widget.theme.textPrimary,
                    ),
                  ),
                ],
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: _animationFooterButton(
                    icon: Icons.flag_outlined,
                    label: tr('sc_tweenStartShort'),
                    onTap: () => _setAnimationPose(start: true),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _animationFooterButton(
                    icon: Icons.flag,
                    label: tr('sc_tweenEndShort'),
                    onTap: () => _setAnimationPose(start: false),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _animationFooterButton(
                    icon: Icons.auto_awesome_motion,
                    label: tr('sc_animationApplyTween'),
                    onTap: _createSelectedTween,
                    emphasized: false,
                    enabled: true,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _animationFooterButton(
                    icon: Icons.add,
                    label: tr('sc_animationAddPose'),
                    onTap: _addAnimationPose,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_deleteFrame'),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 30,
                  ),
                  onPressed: _frameCount > 1 ? _deleteFrame : null,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 17,
                    color: _frameCount > 1
                        ? widget.theme.textSecondary
                        : widget.theme.textSecondary.withValues(alpha: 0.35),
                  ),
                ),
                if (_frameCount > 1) ...[
                  const SizedBox(width: 1),
                  IconButton(
                    tooltip: (_playing || _pendingPreviewPlayback)
                        ? tr('sc_stop')
                        : tr('sc_previewAnimation'),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 30,
                    ),
                    onPressed: _togglePlayback,
                    icon: Icon(
                      (_playing || _pendingPreviewPlayback)
                          ? Icons.stop
                          : Icons.play_arrow,
                      size: 18,
                      color: widget.theme.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
