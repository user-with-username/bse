part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationKeyframeTracksMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildAnimationFrameTracks(
    ScFlashDocument document,
    int selectedLayer,
  ) {
    const cellWidth = 32.0;
    const headerHeight = 22.0;
    const laneHeight = 13.5;
    final trackLabels = <String>[
      tr('sc_animationX'),
      tr('sc_animationY'),
      tr('sc_animationRotation'),
      tr('sc_animationScaleX'),
      tr('sc_animationScaleY'),
      tr('sc_shear'),
      tr('sc_animationOpacity'),
      tr('sc_animationVisibility'),
    ];
    return Container(
      height: headerHeight + laneHeight * _trackCount + 2,
      decoration: BoxDecoration(
        border: Border.all(color: widget.theme.border),
        borderRadius: BorderRadius.circular(7),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Column(
              children: [
                Container(
                  height: headerHeight,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 6),
                  child: _animationSectionLabel(tr('sc_framesUpper')),
                ),
                for (final label in trackLabels)
                  SizedBox(
                    height: laneHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            color: widget.theme.textSecondary,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _frameCount,
              itemBuilder: (context, frame) {
                final visible = document.isLayerVisible(
                  _clipIndex,
                  frame,
                  selectedLayer,
                );
                final keys = _animationTrackKeys(
                  document,
                  selectedLayer,
                  frame,
                );
                final isCurrent = frame == _frameIndex;
                final isStart = frame == _animationStartFrame;
                final isEnd = frame == _animationEndFrame;
                final inTweenSpan =
                    _animationStartFrame != null &&
                    _animationEndFrame != null &&
                    frame > _animationStartFrame! &&
                    frame < _animationEndFrame!;
                final multiSelected = _selectedTimelineFrames.contains(frame);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_frameSelectionMode ||
                        _selectedTimelineFrames.isNotEmpty) {
                      _toggleTimelineFrameSelection(frame);
                    } else {
                      unawaited(_selectFrame(frame));
                    }
                  },
                  onDoubleTap: () => _selectTimelineFrameRange(frame),
                  onLongPressStart: (_) =>
                      _beginTimelineFrameRangeSelection(frame),
                  onLongPressMoveUpdate: (details) {
                    final offset = (details.localPosition.dx / cellWidth)
                        .floor();
                    _extendTimelineFrameRangeSelection(frame + offset);
                  },
                  child: Container(
                    width: cellWidth,
                    decoration: BoxDecoration(
                      color: multiSelected
                          ? widget.theme.textPrimary.withValues(alpha: 0.22)
                          : isCurrent
                          ? widget.theme.textPrimary.withValues(alpha: 0.08)
                          : Colors.transparent,

                      border: Border(
                        left: BorderSide(
                          color: widget.theme.border,
                          width: 0.4,
                        ),
                      ),
                    ),
                    foregroundDecoration: multiSelected
                        ? BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: widget.theme.textPrimary,
                                width: 1.5,
                              ),
                              bottom: BorderSide(
                                color: widget.theme.textPrimary,
                                width: 1.5,
                              ),
                            ),
                          )
                        : null,
                    child: Column(
                      children: [
                        Container(
                          height: headerHeight,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isStart || isEnd
                                    ? widget.theme.textPrimary
                                    : widget.theme.border,
                                width: isStart || isEnd ? 1.2 : 0.4,
                              ),
                            ),
                          ),
                          child: Text(
                            isStart
                                ? 'A'
                                : isEnd
                                ? 'B'
                                : '${frame + 1}',
                            style: TextStyle(
                              color:
                                  multiSelected || isCurrent || isStart || isEnd
                                  ? widget.theme.textPrimary
                                  : widget.theme.textSecondary,
                              fontSize: 9,
                              fontWeight: isCurrent || isStart || isEnd
                                  ? FontWeight.w800
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        for (var lane = 0; lane < _trackCount; lane++)
                          SizedBox(
                            height: laneHeight,
                            child: _animationTrackMarker(
                              lane == 7
                                  ? keys[lane]
                                  : visible &&
                                        keys[lane] &&
                                        !(inTweenSpan &&
                                            _animationTrackEnabled(lane)),
                              tweenFill:
                                  inTweenSpan &&
                                  lane < 7 &&
                                  _animationTrackEnabled(lane) &&
                                  visible,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
