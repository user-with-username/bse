part of '../sc_editor_screen.dart';

mixin _ScEditorHeaderMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildHeader() => SizedBox(
    height: 64,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Center(
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap:
                      _document != null &&
                          _document!.movieClips.isNotEmpty &&
                          !_saving
                      ? _showClipPickerSheet
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w400,
                            color: widget.theme.textPrimary,
                          ),
                        ),
                        ValueListenableBuilder<int>(
                          valueListenable: _playbackFrameIndexNotifier,
                          builder: (context, playbackFrameIndex, child) {
                            final displayedFrame = _playing
                                ? playbackFrameIndex
                                : _frameIndex;
                            return Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _document == null ||
                                            _document!.movieClips.isEmpty
                                        ? tr('sc_symbolLibrary')
                                        : '${_document!.movieClips[_clipIndex].name}  ·  ${displayedFrame + 1}/$_frameCount  ·  $_fps ${tr('sc_fpsSuffix')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: widget.theme.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                if (_document != null &&
                                    _document!.movieClips.isNotEmpty) ...[
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.expand_more,
                                    size: 15,
                                    color: widget.theme.textSecondary,
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr('sc_undo'),
                visualDensity: VisualDensity.compact,
                onPressed: _canUndoEditor
                    ? () {
                        if (!_rendering && !_clipLoading && !_saving)
                          _undoEditor();
                      }
                    : null,
                icon: Icon(
                  Icons.undo_rounded,
                  size: 21,
                  color: _canUndoEditor
                      ? widget.theme.textPrimary
                      : widget.theme.textSecondary.withValues(alpha: 0.35),
                ),
              ),
              IconButton(
                tooltip: tr('sc_redo'),
                visualDensity: VisualDensity.compact,
                onPressed: _canRedoEditor
                    ? () {
                        if (!_rendering && !_clipLoading && !_saving)
                          _redoEditor();
                      }
                    : null,
                icon: Icon(
                  Icons.redo_rounded,
                  size: 21,
                  color: _canRedoEditor
                      ? widget.theme.textPrimary
                      : widget.theme.textSecondary.withValues(alpha: 0.35),
                ),
              ),
              IconButton(
                tooltip: tr('sc_saveFile'),
                onPressed: _saving
                    ? null
                    : () {
                        if (!_saving && !_rendering && !_clipLoading) save();
                      },
                icon: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: widget.theme.textSecondary,
                        ),
                      )
                    : Icon(
                        Icons.save_outlined,
                        size: 24,
                        color: widget.theme.textSecondary,
                      ),
              ),
              IconButton(
                tooltip: tr('sc_close'),
                onPressed: _requestEditorClose,
                icon: Icon(
                  Icons.close,
                  size: 24,
                  color: widget.theme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
