part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineBatchEditingMixin on _ScEditorScreenStateBase {
  @override
  void _insertFrameSnapshots(
    ScFlashDocument document,
    int clip,
    int insertAt,
    List<_ScFrameSnapshot> snapshots,
  ) {
    for (var i = 0; i < snapshots.length; i++) {
      _insertFrameSnapshot(document, clip, insertAt + i, snapshots[i]);
    }
  }

  @override
  void _deleteFrameIndices(
    ScFlashDocument document,
    int clip,
    List<int> indices,
  ) {
    for (final index in indices.reversed) {
      if (document.currentFrameCount(clip) <= 1) break;
      document.deleteFrame(clip, index);
    }
  }

  @override
  int? _shiftMarkerForInsert(int? marker, int insertAt, int count) {
    if (marker == null) return null;
    return marker >= insertAt ? marker + count : marker;
  }

  int? _shiftMarkerForDelete(
    int? marker,
    List<int> deleted,
    int remainingCount,
  ) {
    if (marker == null) return null;
    if (deleted.contains(marker)) return null;
    final shift = deleted.where((index) => index < marker).length;
    return (marker - shift).clamp(0, remainingCount - 1).toInt();
  }

  @override
  void _duplicateSelectedTimelineFrames() {
    final document = _document;
    if (document == null || _selectedTimelineFrames.isEmpty) return;
    final clip = _clipIndex;
    final sourceIndices = _selectedTimelineFrames.toList()..sort();
    final sourceSnapshots = sourceIndices
        .map((frame) => _captureFrameSnapshot(document, clip, frame))
        .toList(growable: false);
    final insertAt = sourceIndices.last + 1;
    final beforeStart = _animationStartFrame;
    final beforeEnd = _animationEndFrame;
    try {
      _insertFrameSnapshots(document, clip, insertAt, sourceSnapshots);
      final afterStart = _shiftMarkerForInsert(
        beforeStart,
        insertAt,
        sourceSnapshots.length,
      );
      final afterEnd = _shiftMarkerForInsert(
        beforeEnd,
        insertAt,
        sourceSnapshots.length,
      );
      final insertedIndices = List<int>.generate(
        sourceSnapshots.length,
        (index) => insertAt + index,
        growable: false,
      );
      void selectInserted() {
        _animationStartFrame = afterStart;
        _animationEndFrame = afterEnd;
        _selectedTimelineFrames
          ..clear()
          ..addAll(insertedIndices);
        _frameSelectionAnchor = insertedIndices.isEmpty
            ? null
            : insertedIndices.first;
      }

      _pushEditorHistory(
        tr('sc_duplicateSelectedFrames'),
        undo: () {
          _deleteFrameIndices(document, clip, insertedIndices);
          _animationStartFrame = beforeStart;
          _animationEndFrame = beforeEnd;
          _selectedTimelineFrames
            ..clear()
            ..addAll(sourceIndices);
          _frameSelectionAnchor = sourceIndices.isEmpty
              ? null
              : sourceIndices.first;
        },
        redo: () {
          _insertFrameSnapshots(document, clip, insertAt, sourceSnapshots);
          selectInserted();
        },
      );
      setState(() {
        selectInserted();
        _frameCount = document.currentFrameCount(clip);
        _frameIndex = insertedIndices.first;
      });
      _refreshAfterTimelineEdit(frame: insertedIndices.first);
      showEditorSnackBar(
        tr('sc_framesDuplicated', args: [insertedIndices.length.toString()]),
      );
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
      _refreshAfterTimelineEdit(frame: _frameIndex);
    }
  }

  @override
  void _deleteSelectedTimelineFrames() {
    final document = _document;
    if (document == null || _selectedTimelineFrames.isEmpty) return;
    final clip = _clipIndex;
    final indices = _selectedTimelineFrames.toList()..sort();

    final maxDelete = math.max(0, document.currentFrameCount(clip) - 1).toInt();
    final deletable = indices.take(maxDelete).toList(growable: false);
    if (deletable.isEmpty) return;
    final snapshots = deletable
        .map((frame) => _captureFrameSnapshot(document, clip, frame))
        .toList(growable: false);
    final beforeStart = _animationStartFrame;
    final beforeEnd = _animationEndFrame;
    try {
      _deleteFrameIndices(document, clip, deletable);
      final afterCount = document.currentFrameCount(clip);
      final afterStart = _shiftMarkerForDelete(
        beforeStart,
        deletable,
        afterCount,
      );
      final afterEnd = _shiftMarkerForDelete(beforeEnd, deletable, afterCount);
      void restoreBeforeSelection() {
        _animationStartFrame = beforeStart;
        _animationEndFrame = beforeEnd;
        _selectedTimelineFrames
          ..clear()
          ..addAll(deletable);
        _frameSelectionAnchor = deletable.isEmpty ? null : deletable.first;
      }

      void restoreAfterSelection() {
        _animationStartFrame = afterStart;
        _animationEndFrame = afterEnd;
        _selectedTimelineFrames.clear();
        _frameSelectionAnchor = null;
      }

      _pushEditorHistory(
        tr('sc_deleteSelectedFrames'),
        undo: () {
          for (var i = 0; i < deletable.length; i++) {
            _insertFrameSnapshot(document, clip, deletable[i], snapshots[i]);
          }
          restoreBeforeSelection();
        },
        redo: () {
          _deleteFrameIndices(document, clip, deletable);
          restoreAfterSelection();
        },
      );
      setState(restoreAfterSelection);
      final nextFrame = deletable.first.clamp(0, afterCount - 1).toInt();
      _refreshAfterTimelineEdit(frame: nextFrame);
      showEditorSnackBar(
        tr('sc_framesDeleted', args: [deletable.length.toString()]),
      );
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
      _refreshAfterTimelineEdit(frame: _frameIndex);
    }
  }
}
