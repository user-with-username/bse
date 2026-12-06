part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineFrameActionsMixin on _ScEditorScreenStateBase {
  @override
  void _addFrame() {
    final document = _document;
    if (document == null) return;
    final clip = _clipIndex;
    try {
      final index = document.addFrame(clip);
      if (index < 0) throw StateError(tr('sc_errorCreateFrame'));
      final after = _captureFrameSnapshot(document, clip, index);
      final beforeStart = _animationStartFrame;
      final beforeEnd = _animationEndFrame;
      _pushEditorHistory(
        tr('sc_addBlankFrame'),
        undo: () {
          document.deleteFrame(clip, index);
          _animationStartFrame = beforeStart;
          _animationEndFrame = beforeEnd;
        },
        redo: () {
          final added = document.addFrame(clip);
          if (added < 0) throw StateError(tr('sc_errorCreateFrame'));
          _applyFrameSnapshot(document, clip, added, after);
          _animationStartFrame = beforeStart;
          _animationEndFrame = beforeEnd;
        },
      );
      _frameCount++;
      _refreshAfterTimelineEdit(frame: index);
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _duplicateFrame() {
    final document = _document;
    if (document == null) return;
    final clip = _clipIndex;
    try {
      final index = document.duplicateFrame(clip, _frameIndex);
      if (index < 0) throw StateError(tr('sc_errorDuplicateFrame'));
      final duplicated = _captureFrameSnapshot(document, clip, index);
      final beforeStart = _animationStartFrame;
      final beforeEnd = _animationEndFrame;
      final afterStart = _shiftMarkerForInsert(beforeStart, index, 1);
      final afterEnd = _shiftMarkerForInsert(beforeEnd, index, 1);
      _pushEditorHistory(
        tr('sc_duplicateFrame'),
        undo: () {
          document.deleteFrame(clip, index);
          _animationStartFrame = beforeStart;
          _animationEndFrame = beforeEnd;
        },
        redo: () {
          _insertFrameSnapshot(document, clip, index, duplicated);
          _animationStartFrame = afterStart;
          _animationEndFrame = afterEnd;
        },
      );
      setState(() {
        _animationStartFrame = afterStart;
        _animationEndFrame = afterEnd;
      });
      _frameCount++;
      _refreshAfterTimelineEdit(frame: index);
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _deleteFrame() {
    final document = _document;
    if (document == null || _frameCount <= 1) return;
    final clip = _clipIndex;
    final deletedIndex = _frameIndex;
    try {
      final deleted = _captureFrameSnapshot(document, clip, deletedIndex);
      final beforeStart = _animationStartFrame;
      final beforeEnd = _animationEndFrame;
      document.deleteFrame(clip, deletedIndex);
      int? shiftDeleted(int? marker) {
        if (marker == null || marker == deletedIndex) return null;
        return marker > deletedIndex ? marker - 1 : marker;
      }

      final afterStart = shiftDeleted(beforeStart);
      final afterEnd = shiftDeleted(beforeEnd);
      _pushEditorHistory(
        tr('sc_deleteFrame'),
        undo: () {
          _insertFrameSnapshot(document, clip, deletedIndex, deleted);
          _animationStartFrame = beforeStart;
          _animationEndFrame = beforeEnd;
        },
        redo: () {
          document.deleteFrame(clip, deletedIndex);
          _animationStartFrame = afterStart;
          _animationEndFrame = afterEnd;
        },
      );
      setState(() {
        _animationStartFrame = afterStart;
        _animationEndFrame = afterEnd;
      });
      _frameCount = (_frameCount - 1).clamp(1, 65535).toInt();
      _refreshAfterTimelineEdit(
        frame: deletedIndex.clamp(0, _frameCount - 1).toInt(),
      );
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _saveFrameLabel(String value) {
    final document = _document;
    if (!mounted || document == null || _rendering || _clipLoading || _saving)
      return;
    try {
      final clip = _clipIndex;
      final frame = _frameIndex;
      final previous = document.frameLabel(clip, frame);
      if (previous == value) return;
      document.setFrameLabel(clip, frame, value);
      _pushEditorHistory(
        tr('sc_frameLabelUpdated'),
        undo: () => document.setFrameLabel(clip, frame, previous),
        redo: () => document.setFrameLabel(clip, frame, value),
      );
      setState(() {});
      showEditorSnackBar(tr('sc_frameLabelUpdated'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  void _saveFps(String value) {
    final document = _document;
    if (!mounted || document == null || _rendering || _clipLoading || _saving)
      return;
    final fps = int.tryParse(value);
    if (fps == null || fps < 1 || fps > 120) {
      showEditorSnackBar(tr('sc_fpsRangeError'), isError: true);
      return;
    }
    try {
      final clip = _clipIndex;
      final previous = document.currentFrameRate(clip);
      if (previous == fps) return;
      document.setFrameRate(clip, fps);
      _pushEditorHistory(
        tr('sc_frameRateUpdated'),
        undo: () => document.setFrameRate(clip, previous),
        redo: () => document.setFrameRate(clip, fps),
      );
      setState(() => _fps = fps);
      showEditorSnackBar(tr('sc_frameRateUpdated'));
    } catch (e) {
      if (mounted) showEditorSnackBar(_localizedError(e), isError: true);
    }
  }

  @override
  Future<void> _showTweenSheet() => _showAnimationStudio();
}
