part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineClipboardScrollMixin on _ScEditorScreenStateBase {
  @override
  void _pasteCopiedTimelineFrames() {
    final document = _document;
    if (document == null || _frameClipboard.isEmpty) {
      showEditorSnackBar(tr('sc_frameClipboardEmpty'));
      return;
    }
    final clip = _clipIndex;
    final insertAt = (_frameIndex + 1)
        .clamp(0, document.currentFrameCount(clip))
        .toInt();
    final copies = List<_ScFrameSnapshot>.of(_frameClipboard);
    final beforeStart = _animationStartFrame;
    final beforeEnd = _animationEndFrame;
    try {
      _insertFrameSnapshots(document, clip, insertAt, copies);
      final afterStart = _shiftMarkerForInsert(
        beforeStart,
        insertAt,
        copies.length,
      );
      final afterEnd = _shiftMarkerForInsert(
        beforeEnd,
        insertAt,
        copies.length,
      );
      final inserted = List<int>.generate(
        copies.length,
        (index) => insertAt + index,
        growable: false,
      );
      void selectPasted() {
        _animationStartFrame = afterStart;
        _animationEndFrame = afterEnd;
        _selectedTimelineFrames
          ..clear()
          ..addAll(inserted);
        _frameSelectionAnchor = inserted.first;
      }

      _pushEditorHistory(
        tr('sc_pasteFrames'),
        undo: () {
          _deleteFrameIndices(document, clip, inserted);
          _animationStartFrame = beforeStart;
          _animationEndFrame = beforeEnd;
          _selectedTimelineFrames.clear();
          _frameSelectionAnchor = null;
        },
        redo: () {
          _insertFrameSnapshots(document, clip, insertAt, copies);
          selectPasted();
        },
      );
      setState(() {
        selectPasted();
        _frameCount = document.currentFrameCount(clip);
        _frameIndex = inserted.first;
      });
      _refreshAfterTimelineEdit(frame: inserted.first);
      showEditorSnackBar(
        tr('sc_framesPasted', args: [inserted.length.toString()]),
      );
    } catch (e) {
      showEditorSnackBar(_localizedError(e), isError: true);
      _refreshAfterTimelineEdit(frame: _frameIndex);
    }
  }

  @override
  Future<void> _showTimelineSelectionActions() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: widget.theme.surface,
      sheetAnimationStyle: AnimationStyle.noAnimation,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetHeader(
              tr(
                'sc_selectedFrames',
                args: [_selectedTimelineFrames.length.toString()],
              ),
            ),
            Divider(height: 1, color: widget.theme.border),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.select_all,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_selectAllFrames'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'all'),
            ),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.content_cut,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_cutFrames'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'cut'),
            ),
            ListTile(
              dense: true,
              leading: Icon(Icons.copy, color: widget.theme.textSecondary),
              title: Text(
                tr('sc_copyFrames'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'copy'),
            ),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.content_paste,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_pasteFrames'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'paste'),
            ),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.library_add,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_duplicateSelectedFrames'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'duplicate'),
            ),
            ListTile(
              dense: true,
              leading: Icon(
                Icons.delete_outline,
                color: widget.theme.textSecondary,
              ),
              title: Text(
                tr('sc_deleteSelectedFrames'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
            ListTile(
              dense: true,
              leading: Icon(Icons.close, color: widget.theme.textSecondary),
              title: Text(
                tr('sc_clearFrameSelection'),
                style: TextStyle(color: widget.theme.textPrimary),
              ),
              onTap: () => Navigator.pop(sheetContext, 'clear'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'all':
        setState(() {
          _frameSelectionMode = true;
          _selectedTimelineFrames
            ..clear()
            ..addAll(List<int>.generate(_frameCount, (i) => i));
          _frameSelectionAnchor = _frameCount > 0 ? 0 : null;
        });
        break;
      case 'cut':
        _cutSelectedTimelineFrames();
        break;
      case 'copy':
        _copySelectedTimelineFrames();
        break;
      case 'paste':
        _pasteCopiedTimelineFrames();
        break;
      case 'duplicate':
        _duplicateSelectedTimelineFrames();
        break;
      case 'delete':
        _deleteSelectedTimelineFrames();
        break;
      case 'clear':
        _clearTimelineFrameSelection();
        break;
    }
  }

  @override
  void _ensureTimelineScrollControllers(int layerCount) {
    _timelineRulerScrollController ??= _createSyncedTimelineController();

    if (_timelineLayerScrollControllers.length > 96) {
      final stale = _timelineLayerScrollControllers.entries
          .where((entry) => !entry.value.hasClients)
          .map((entry) => entry.key)
          .take(_timelineLayerScrollControllers.length - 64)
          .toList(growable: false);
      for (final key in stale) {
        _timelineLayerScrollControllers.remove(key)?.dispose();
      }
    }
  }

  ScrollController _createSyncedTimelineController() {
    late final ScrollController controller;
    controller = ScrollController(
      initialScrollOffset: _timelineScrollOffset,
      onAttach: (position) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              !controller.hasClients ||
              !position.hasContentDimensions)
            return;
          final target = _timelineScrollOffset
              .clamp(0.0, position.maxScrollExtent)
              .toDouble();
          if ((position.pixels - target).abs() > 0.5) position.jumpTo(target);
        });
      },
    )..addListener(() => _syncTimelineScroll(controller));
    return controller;
  }

  @override
  ScrollController _timelineControllerForLayer(int layerIndex) {
    final existing = _timelineLayerScrollControllers[layerIndex];
    if (existing != null) return existing;
    final created = _createSyncedTimelineController();
    _timelineLayerScrollControllers[layerIndex] = created;
    if (_timelineLayerScrollControllers.length > 96)
      _ensureTimelineScrollControllers(_layers.length);
    return created;
  }
}
