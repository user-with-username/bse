part of '../sc_editor_screen.dart';

class _ScLayerOrderStep {
  final int fromIndex;
  final int direction;

  const _ScLayerOrderStep(this.fromIndex, this.direction);
}

class _ScDeletedLayerRecord {
  final int originalIndex;
  final ScLayerInfo layer;
  final List<_ScFrameLayerSnapshot> frameStates;

  const _ScDeletedLayerRecord({
    required this.originalIndex,
    required this.layer,
    required this.frameStates,
  });
}

mixin _ScEditorLayerMultiActionsMixin on _ScEditorScreenStateBase {
  void _clearLayerMultiSelection() {
    if (!_layerMultiSelectMode && _selectedLayerIndices.isEmpty) return;
    setState(() {
      _layerMultiSelectMode = false;
      _selectedLayerIndices.clear();
    });
  }

  Future<void> _deleteMultiSelectedLayers() async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    final clip = _clipIndex;
    final selected =
        _selectedLayerIndices
            .where((index) => index >= 0 && index < _layers.length)
            .toList()
          ..sort();
    if (selected.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.theme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: widget.theme.border),
        ),
        title: Text(
          tr('sc_deleteObjectTitle'),
          style: TextStyle(
            color: widget.theme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          tr('sc_deleteLayersMessage', args: [selected.length.toString()]),
          style: TextStyle(color: widget.theme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              tr('sc_cancel'),
              style: TextStyle(color: widget.theme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              tr('sc_deleteObject'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        _document != document ||
        _clipIndex != clip ||
        _saving ||
        _rendering ||
        _clipLoading)
      return;

    final frameCount = document.currentFrameCount(clip);
    final records = <_ScDeletedLayerRecord>[];
    for (final index in selected) {
      final states = <_ScFrameLayerSnapshot>[];
      for (var frame = 0; frame < frameCount; frame++) {
        final visible = document.isLayerVisible(clip, frame, index);

        states.add(
          _ScFrameLayerSnapshot(
            visible: visible,
            transform: document.layerTransform(clip, frame, index),
            alpha: document.layerAlpha(clip, frame, index) ?? 100.0,
          ),
        );
      }
      records.add(
        _ScDeletedLayerRecord(
          originalIndex: index,
          layer: _layers[index],
          frameStates: states,
        ),
      );
    }

    void restoreRecords(Iterable<_ScDeletedLayerRecord> sourceRecords) {
      final ordered = sourceRecords.toList()
        ..sort((a, b) => a.originalIndex.compareTo(b.originalIndex));
      for (final record in ordered) {
        var restoredIndex = document.addLayer(
          clip,
          _frameIndex
              .clamp(0, math.max(0, document.currentFrameCount(clip) - 1))
              .toInt(),
          record.layer.symbolId,
          record.layer.name,
        );
        if (restoredIndex < 0) throw StateError(tr('sc_errorAddSymbol'));
        while (restoredIndex > record.originalIndex) {
          final moved = document.moveLayer(clip, restoredIndex, -1);
          if (moved < 0) throw StateError(tr('sc_operationFailed'));
          restoredIndex = moved;
        }

        for (var frame = 0; frame < record.frameStates.length; frame++) {
          final state = record.frameStates[frame];
          final visibleNow = document.isLayerVisible(
            clip,
            frame,
            record.originalIndex,
          );
          if (state.visible) {
            if (!visibleNow)
              document.setLayerVisible(clip, frame, record.originalIndex, true);
            if (state.transform != null) {
              document.setLayerTransform(
                clip,
                frame,
                record.originalIndex,
                state.transform!,
              );
            }
            document.setLayerAlpha(
              clip,
              frame,
              record.originalIndex,
              state.alpha,
            );
          } else {
            if (!visibleNow)
              document.setLayerVisible(clip, frame, record.originalIndex, true);
            if (state.transform != null) {
              document.setLayerTransform(
                clip,
                frame,
                record.originalIndex,
                state.transform!,
              );
            }
            document.setLayerAlpha(
              clip,
              frame,
              record.originalIndex,
              state.alpha,
            );
            document.setLayerVisible(clip, frame, record.originalIndex, false);
          }
        }
      }
    }

    final deletedSuccessfully = <_ScDeletedLayerRecord>[];
    var historyCommitted = false;
    try {
      for (final record in records.reversed) {
        document.deleteLayer(clip, record.originalIndex);
        deletedSuccessfully.add(record);
      }

      _pushEditorHistory(
        tr('sc_deleteObject'),
        undo: () => restoreRecords(records),
        redo: () {
          for (final record in records.reversed) {
            document.deleteLayer(clip, record.originalIndex);
          }
        },
      );
      historyCommitted = true;
      await _refreshLayers(keepSelection: false);
      if (!mounted || _document != document) return;
      setState(() {
        _selectedLayer = null;
        _transform = null;
        _alpha = 100.0;
        _selectedLayerIndices.clear();
        _layerMultiSelectMode = false;
      });
      await _renderStage(maxDimension: 2048);
      if (mounted) showEditorSnackBar(tr('sc_objectDeleted'));
    } catch (error) {
      if (!historyCommitted) {
        try {
          restoreRecords(deletedSuccessfully);
        } catch (_) {}
      }
      if (mounted) showEditorSnackBar(_localizedError(error), isError: true);
      await _refreshLayers(keepSelection: false);
    }
  }

  Future<void> _reorderLayerSelectionBefore(
    Set<int> sourceIndices,
    int targetIndex,
  ) async {
    final document = _document;
    if (document == null || _saving || _rendering || _clipLoading) return;
    final clip = _clipIndex;
    final selected = sourceIndices
        .where((index) => index >= 0 && index < _layers.length)
        .toSet();
    if (selected.isEmpty ||
        targetIndex < 0 ||
        targetIndex > _layers.length ||
        (targetIndex < _layers.length && selected.contains(targetIndex)))
      return;

    final previousSelectedIndices = Set<int>.from(_selectedLayerIndices);
    final previousSelectionMode = _layerMultiSelectMode;
    final previousActiveLayer = _selectedLayer;
    final originalTokens = List<int>.generate(_layers.length, (index) => index);
    final desired = originalTokens
        .where((token) => !selected.contains(token))
        .toList();
    final insertAt = targetIndex == _layers.length
        ? desired.length
        : desired.indexOf(targetIndex);
    if (insertAt < 0) return;
    final selectedInOrder = selected.toList()..sort();
    desired.insertAll(insertAt, selectedInOrder);
    final working = List<int>.from(originalTokens);
    final steps = <_ScLayerOrderStep>[];
    var historyCommitted = false;

    try {
      for (var destination = 0; destination < desired.length; destination++) {
        final token = desired[destination];
        var current = working.indexOf(token);
        while (current > destination) {
          final moved = document.moveLayer(clip, current, -1);
          if (moved < 0) throw StateError(tr('sc_operationFailed'));
          steps.add(_ScLayerOrderStep(current, -1));
          working.removeAt(current);
          working.insert(current - 1, token);
          current--;
        }
        while (current < destination) {
          final moved = document.moveLayer(clip, current, 1);
          if (moved < 0) throw StateError(tr('sc_operationFailed'));
          steps.add(_ScLayerOrderStep(current, 1));
          working.removeAt(current);
          working.insert(current + 1, token);
          current++;
        }
      }
      if (steps.isEmpty) return;

      final newSelected = selected
          .map((token) => desired.indexOf(token))
          .where((i) => i >= 0)
          .toSet();
      final keepMultiSelection = _layerMultiSelectMode || selected.length > 1;
      final newActiveLayer = newSelected.isEmpty ? null : newSelected.first;

      void syncSelection(Set<int> indices, bool multiMode, int? activeLayer) {
        if (!mounted || _document != document || _clipIndex != clip) return;
        final valid = indices
            .where((index) => index >= 0 && index < _layers.length)
            .toSet();
        final active =
            activeLayer != null &&
                activeLayer >= 0 &&
                activeLayer < _layers.length
            ? activeLayer
            : null;
        final frame = _frameIndex
            .clamp(0, math.max(0, document.currentFrameCount(clip) - 1))
            .toInt();
        setState(() {
          _selectedLayerIndices
            ..clear()
            ..addAll(valid);
          _layerMultiSelectMode = multiMode && valid.isNotEmpty;
          _selectedLayer = active;
          _transform = active == null
              ? null
              : document.layerTransform(clip, frame, active);
          _alpha = active == null
              ? 100.0
              : (document.layerAlpha(clip, frame, active) ?? 100.0);
        });
      }

      void undoOrder() {
        for (final step in steps.reversed) {
          final moved = document.moveLayer(
            clip,
            step.fromIndex + step.direction,
            -step.direction,
          );
          if (moved < 0) throw StateError(tr('sc_operationFailed'));
        }
        syncSelection(
          previousSelectedIndices,
          previousSelectionMode,
          previousActiveLayer,
        );
      }

      void redoOrder() {
        for (final step in steps) {
          final moved = document.moveLayer(
            clip,
            step.fromIndex,
            step.direction,
          );
          if (moved < 0) throw StateError(tr('sc_operationFailed'));
        }
        syncSelection(
          keepMultiSelection ? newSelected : const <int>{},
          keepMultiSelection,
          newActiveLayer,
        );
      }

      _pushEditorHistory(tr('sc_moveLayer'), undo: undoOrder, redo: redoOrder);
      historyCommitted = true;
      await _refreshLayers(keepSelection: false);
      if (!mounted || _document != document) return;
      setState(() {
        _selectedLayerIndices
          ..clear()
          ..addAll(keepMultiSelection ? newSelected : const <int>{});
        _layerMultiSelectMode = keepMultiSelection;
        _selectedLayer = newSelected.isEmpty
            ? desired.indexOf(targetIndex)
            : newSelected.first;
        _transform = _selectedLayer == null
            ? null
            : document.layerTransform(clip, _frameIndex, _selectedLayer!);
        _alpha = _selectedLayer == null
            ? 100.0
            : (document.layerAlpha(clip, _frameIndex, _selectedLayer!) ??
                  100.0);
      });
      await _renderStage(maxDimension: 2048);
    } catch (error) {
      if (!historyCommitted) {
        try {
          for (final step in steps.reversed) {
            document.moveLayer(
              clip,
              step.fromIndex + step.direction,
              -step.direction,
            );
          }
        } catch (_) {}
      }
      if (mounted) showEditorSnackBar(_localizedError(error), isError: true);
      await _refreshLayers(keepSelection: false);
    }
  }
}
