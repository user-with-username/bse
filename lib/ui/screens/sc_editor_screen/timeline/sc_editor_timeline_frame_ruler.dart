part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineFrameRulerMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildTimelineFrameRuler(TextEditingController frameLabelController) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          SizedBox(
            width: 128,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextField(
                controller: frameLabelController,
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 11),
                decoration: InputDecoration(
                  hintText: tr('sc_frameLabelHint'),
                  hintStyle: TextStyle(
                    color: widget.theme.textSecondary,
                    fontSize: 9,
                  ),
                  isDense: true,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 7,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: widget.theme.border),
                  ),
                ),
                maxLength: 255,
                onSubmitted: _saveFrameLabel,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _timelineRulerScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: _frameCount,
              itemBuilder: (context, index) {
                final label = _document!.frameLabel(_clipIndex, index);
                final multiSelected = _selectedTimelineFrames.contains(index);
                return ValueListenableBuilder<int>(
                  valueListenable: _playbackFrameIndexNotifier,
                  builder: (context, playbackFrameIndex, child) {
                    final active =
                        index == (_playing ? playbackFrameIndex : _frameIndex);
                    return GestureDetector(
                      onTap: () {
                        if (!mounted || _document == null) return;
                        if (_frameSelectionMode ||
                            _selectedTimelineFrames.isNotEmpty) {
                          _toggleTimelineFrameSelection(index);
                          return;
                        }
                        _selectFrame(index);
                        frameLabelController.text = _document!.frameLabel(
                          _clipIndex,
                          index,
                        );
                      },
                      onDoubleTap: () => _selectTimelineFrameRange(index),
                      onLongPressStart: (_) =>
                          _beginTimelineFrameRangeSelection(index),
                      onLongPressMoveUpdate: (details) {
                        final offset = (details.localPosition.dx / 44.0)
                            .floor();
                        _extendTimelineFrameRangeSelection(index + offset);
                      },
                      child: Container(
                        width: 42,
                        margin: const EdgeInsets.only(
                          right: 2,
                          top: 3,
                          bottom: 3,
                        ),
                        decoration: BoxDecoration(
                          color: multiSelected
                              ? widget.theme.textPrimary.withValues(alpha: 0.24)
                              : active
                              ? widget.theme.textPrimary
                              : widget.theme.bg,
                          border: Border.all(
                            color: multiSelected || active
                                ? widget.theme.textPrimary
                                : widget.theme.border,
                            width: multiSelected || active ? 1.7 : 1,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${index + 1}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: multiSelected
                                            ? widget.theme.textPrimary
                                            : active
                                            ? widget.theme.bg
                                            : widget.theme.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 9,
                                      ),
                                    ),
                                    if (label.isNotEmpty)
                                      Icon(
                                        Icons.flag,
                                        size: 7,
                                        color: multiSelected
                                            ? widget.theme.textPrimary
                                            : active
                                            ? widget.theme.bg
                                            : widget.theme.textSecondary,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            if (multiSelected)
                              Positioned(
                                top: 1,
                                right: 2,
                                child: Icon(
                                  Icons.check_circle,
                                  size: 9,
                                  color: widget.theme.textPrimary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
