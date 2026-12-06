part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationLayersTabMixin on _ScEditorScreenStateBase {
  void _toggleAnimationLayerSelection(int index) {
    if (index < 0 || index >= _layers.length) return;

    if (!_layerMultiSelectMode) {
      _clearLayerMultiSelection();
      _selectLayer(index);
      return;
    }

    if (_selectedLayerIndices.contains(index)) {
      final remaining = Set<int>.from(_selectedLayerIndices)..remove(index);
      final needsReplacement = _selectedLayer == index;
      setState(() {
        _selectedLayerIndices
          ..clear()
          ..addAll(remaining);
        if (remaining.isEmpty) {
          _layerMultiSelectMode = false;
          _selectedLayer = null;
          _transform = null;
          _alpha = 100.0;
        }
      });
      if (needsReplacement && remaining.isNotEmpty) {
        _selectLayer(remaining.first);
      }
      return;
    }

    _selectLayer(index);
    setState(() => _selectedLayerIndices.add(index));
  }

  @override
  Widget _buildAnimationLayersTab(ScFlashDocument document, int selectedLayer) {
    final multiCount = _selectedLayerIndices.length;
    final selectionMode = _layerMultiSelectMode;
    return Column(
      children: [
        if (selectionMode)
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: widget.theme.textPrimary.withValues(alpha: 0.05),
              border: Border(bottom: BorderSide(color: widget.theme.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('sc_layersSelectedCount', args: [multiCount.toString()]),
                    style: TextStyle(
                      color: widget.theme.textPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_selectAllLayers'),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: _layers.isEmpty
                      ? null
                      : () => setState(() {
                          _selectedLayerIndices
                            ..clear()
                            ..addAll(
                              List<int>.generate(_layers.length, (i) => i),
                            );
                        }),
                  icon: Icon(
                    Icons.select_all,
                    size: 17,
                    color: widget.theme.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_deleteObject'),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: multiCount == 0
                      ? null
                      : () => unawaited(_deleteMultiSelectedLayers()),
                  icon: Icon(
                    Icons.delete_outline,
                    size: 17,
                    color: multiCount == 0
                        ? widget.theme.textSecondary
                        : const Color(0xFFE35D5D),
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_clearLayerSelection'),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: _clearLayerMultiSelection,
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: widget.theme.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 5, 10, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('sc_animationLayersHint'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.theme.textSecondary,
                      fontSize: 9,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('sc_selectLayers'),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 28,
                  ),
                  onPressed: _layers.isEmpty
                      ? null
                      : () {
                          setState(() {
                            _layerMultiSelectMode = true;
                            _selectedLayerIndices
                              ..clear()
                              ..addAll(
                                selectedLayer >= 0 &&
                                        selectedLayer < _layers.length
                                    ? <int>[selectedLayer]
                                    : const <int>[],
                              );
                          });
                        },
                  icon: Icon(
                    Icons.checklist,
                    size: 18,
                    color: widget.theme.textSecondary,
                  ),
                ),
                Tooltip(
                  message: tr('sc_animationAddLayer'),
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 28,
                    ),
                    onPressed: _showAddLayerSheet,
                    icon: Icon(
                      Icons.add,
                      size: 19,
                      color: widget.theme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _layersLoading
              ? Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: widget.theme.textSecondary,
                    ),
                  ),
                )
              : _layers.isEmpty
              ? Center(
                  child: Text(
                    tr('sc_animationNoLayers'),
                    style: TextStyle(
                      color: widget.theme.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
                  itemCount: _layers.length + 1,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(320),
                  addAutomaticKeepAlives: false,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: widget.theme.border),
                  itemBuilder: (context, index) {
                    if (index == _layers.length) {
                      return DragTarget<Set<int>>(
                        onWillAcceptWithDetails: (details) => details.data.any(
                          (i) => i >= 0 && i < _layers.length,
                        ),
                        onAcceptWithDetails: (details) => unawaited(
                          _reorderLayerSelectionBefore(
                            details.data,
                            _layers.length,
                          ),
                        ),
                        builder: (context, candidates, rejected) => Container(
                          height: 38,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color: candidates.isNotEmpty
                                ? widget.theme.textPrimary.withValues(
                                    alpha: 0.10,
                                  )
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: candidates.isNotEmpty
                                  ? widget.theme.textPrimary
                                  : widget.theme.border.withValues(alpha: 0.55),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.vertical_align_bottom,
                                size: 14,
                                color: widget.theme.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                tr('sc_moveLayersToEnd'),
                                style: TextStyle(
                                  color: widget.theme.textSecondary,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final layer = _layers[index];
                    final active = selectedLayer == index;
                    final multiSelected = _selectedLayerIndices.contains(index);
                    final visible = document.isLayerVisible(
                      _clipIndex,
                      _frameIndex,
                      index,
                    );
                    final nested = document.movieClipIndexById(layer.symbolId);
                    return LayoutBuilder(
                      builder: (rowContext, _) {
                        int insertionIndexFor(Offset globalPosition) {
                          final renderObject = rowContext.findRenderObject();
                          if (renderObject is RenderBox) {
                            final localPosition = renderObject.globalToLocal(
                              globalPosition,
                            );
                            if (localPosition.dy >=
                                renderObject.size.height / 2) {
                              return index + 1;
                            }
                          }
                          return index;
                        }

                        return DragTarget<Set<int>>(
                          onWillAcceptWithDetails: (details) {
                            final incoming = details.data
                                .where((i) => i >= 0 && i < _layers.length)
                                .toSet();
                            if (incoming.isEmpty) return false;
                            final insertionIndex = insertionIndexFor(
                              details.offset,
                            );
                            return insertionIndex >= _layers.length ||
                                !incoming.contains(insertionIndex);
                          },
                          onAcceptWithDetails: (details) {
                            unawaited(
                              _reorderLayerSelectionBefore(
                                details.data,
                                insertionIndexFor(details.offset),
                              ),
                            );
                          },
                          builder: (context, candidates, rejected) {
                            final dropActive = candidates.isNotEmpty;
                            return Material(
                              color: dropActive
                                  ? widget.theme.textPrimary.withValues(
                                      alpha: 0.13,
                                    )
                                  : multiSelected
                                  ? widget.theme.textPrimary.withValues(
                                      alpha: 0.12,
                                    )
                                  : active
                                  ? widget.theme.textPrimary.withValues(
                                      alpha: 0.07,
                                    )
                                  : Colors.transparent,
                              child: Container(
                                height: 42,
                                decoration: BoxDecoration(
                                  border: dropActive
                                      ? Border.all(
                                          color: widget.theme.textPrimary,
                                          width: 1.2,
                                        )
                                      : null,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    const SizedBox(width: 4),
                                    SizedBox(
                                      width: 30,
                                      child: Center(
                                        child: selectionMode
                                            ? IconButton(
                                                tooltip: multiSelected
                                                    ? tr(
                                                        'sc_clearLayerSelection',
                                                      )
                                                    : tr('sc_selectLayers'),
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints.tightFor(
                                                      width: 30,
                                                      height: 36,
                                                    ),
                                                onPressed: () =>
                                                    _toggleAnimationLayerSelection(
                                                      index,
                                                    ),
                                                icon: Icon(
                                                  multiSelected
                                                      ? Icons.check_circle
                                                      : Icons.circle_outlined,
                                                  size: 17,
                                                  color: multiSelected
                                                      ? widget.theme.textPrimary
                                                      : widget
                                                            .theme
                                                            .textSecondary,
                                                ),
                                              )
                                            : Text(
                                                '${index + 1}',
                                                style: TextStyle(
                                                  color: widget
                                                      .theme
                                                      .textSecondary,
                                                  fontSize: 9,
                                                ),
                                              ),
                                      ),
                                    ),
                                    Draggable<Set<int>>(
                                      axis: Axis.vertical,
                                      affinity: Axis.vertical,
                                      data: selectionMode && multiSelected
                                          ? Set<int>.from(_selectedLayerIndices)
                                          : <int>{index},
                                      maxSimultaneousDrags: 1,
                                      onDragUpdate: (details) {
                                        final scrollable = Scrollable.of(
                                          rowContext,
                                        );
                                        final viewport = scrollable.context
                                            .findRenderObject();
                                        if (viewport is! RenderBox ||
                                            !viewport.hasSize)
                                          return;

                                        final localPosition = viewport
                                            .globalToLocal(
                                              details.globalPosition,
                                            );
                                        const edgeSize = 52.0;
                                        const scrollStep = 12.0;
                                        final position = scrollable.position;
                                        double? targetOffset;

                                        if (localPosition.dy < edgeSize) {
                                          targetOffset =
                                              position.pixels - scrollStep;
                                        } else if (localPosition.dy >
                                            viewport.size.height - edgeSize) {
                                          targetOffset =
                                              position.pixels + scrollStep;
                                        }

                                        if (targetOffset != null) {
                                          final clampedOffset = targetOffset
                                              .clamp(
                                                position.minScrollExtent,
                                                position.maxScrollExtent,
                                              )
                                              .toDouble();
                                          if (clampedOffset !=
                                              position.pixels) {
                                            position.jumpTo(clampedOffset);
                                          }
                                        }
                                      },
                                      onDragStarted: () {
                                        if (selectionMode) {
                                          if (!multiSelected) {
                                            setState(() {
                                              _selectedLayerIndices
                                                ..clear()
                                                ..add(index);
                                            });
                                            _selectLayer(index);
                                          }
                                        } else {
                                          _clearLayerMultiSelection();
                                          _selectLayer(index);
                                        }
                                      },
                                      feedback: Material(
                                        color: widget.theme.surface,
                                        elevation: 6,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.layers_outlined,
                                                size: 15,
                                                color: widget.theme.textPrimary,
                                              ),
                                              const SizedBox(width: 7),
                                              Text(
                                                selectionMode && multiSelected
                                                    ? tr(
                                                        'sc_layersSelectedCount',
                                                        args: [
                                                          _selectedLayerIndices
                                                              .length
                                                              .toString(),
                                                        ],
                                                      )
                                                    : layer.name,
                                                style: TextStyle(
                                                  color:
                                                      widget.theme.textPrimary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      childWhenDragging: SizedBox(
                                        width: 44,
                                        height: 42,
                                        child: Center(
                                          child: Icon(
                                            Icons.drag_indicator,
                                            size: 18,
                                            color: widget.theme.textSecondary
                                                .withValues(alpha: 0.35),
                                          ),
                                        ),
                                      ),
                                      child: SizedBox(
                                        width: 44,
                                        height: 42,
                                        child: Center(
                                          child: Icon(
                                            Icons.drag_indicator,
                                            size: 19,
                                            color: widget.theme.textSecondary
                                                .withValues(alpha: 0.72),
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints:
                                          const BoxConstraints.tightFor(
                                            width: 30,
                                            height: 32,
                                          ),
                                      onPressed: () {
                                        try {
                                          final clip = _clipIndex;
                                          final frame = _frameIndex;
                                          final before = _captureLayerSnapshot(
                                            document,
                                            clip,
                                            frame,
                                            index,
                                          );
                                          document.setLayerVisible(
                                            clip,
                                            frame,
                                            index,
                                            !visible,
                                          );
                                          final after = _captureLayerSnapshot(
                                            document,
                                            clip,
                                            frame,
                                            index,
                                          );
                                          _pushEditorHistory(
                                            tr('sc_changeVisibility'),
                                            undo: () => _applyLayerSnapshot(
                                              document,
                                              clip,
                                              frame,
                                              index,
                                              before,
                                            ),
                                            redo: () => _applyLayerSnapshot(
                                              document,
                                              clip,
                                              frame,
                                              index,
                                              after,
                                            ),
                                          );
                                          if (index == _selectedLayer) {
                                            setState(
                                              () => _transform = visible
                                                  ? null
                                                  : document.layerTransform(
                                                      clip,
                                                      frame,
                                                      index,
                                                    ),
                                            );
                                          } else {
                                            setState(() {});
                                          }
                                          unawaited(
                                            _renderStage(maxDimension: 2048),
                                          );
                                        } catch (e) {
                                          showEditorSnackBar(
                                            _localizedError(e),
                                            isError: true,
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        visible
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 15,
                                        color: visible
                                            ? widget.theme.textSecondary
                                            : widget.theme.textSecondary
                                                  .withValues(alpha: 0.42),
                                      ),
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(4),
                                        onTap: () =>
                                            _toggleAnimationLayerSelection(
                                              index,
                                            ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              nested == null
                                                  ? Icons.layers_outlined
                                                  : Icons.movie_outlined,
                                              size: 15,
                                              color: multiSelected || active
                                                  ? widget.theme.textPrimary
                                                  : widget.theme.textSecondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                layer.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: multiSelected || active
                                                      ? widget.theme.textPrimary
                                                      : widget
                                                            .theme
                                                            .textSecondary,
                                                  fontSize: 10,
                                                  fontWeight:
                                                      multiSelected || active
                                                      ? FontWeight.w700
                                                      : FontWeight.normal,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (nested != null && nested >= 0)
                                      IconButton(
                                        tooltip: tr('sc_animationOpenPart'),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints:
                                            const BoxConstraints.tightFor(
                                              width: 30,
                                              height: 32,
                                            ),
                                        onPressed: () =>
                                            unawaited(_activateClip(nested!)),
                                        icon: Icon(
                                          Icons.chevron_right,
                                          size: 17,
                                          color: widget.theme.textSecondary,
                                        ),
                                      ),
                                    PopupMenuButton<String>(
                                      tooltip: tr('sc_moreActions'),
                                      padding: EdgeInsets.zero,
                                      iconSize: 16,
                                      icon: Icon(
                                        Icons.more_vert,
                                        size: 16,
                                        color: widget.theme.textSecondary,
                                      ),
                                      color: widget.theme.surface,
                                      onSelected: (action) {
                                        switch (action) {
                                          case 'rename':
                                            unawaited(_renameLayer(index));
                                            break;
                                          case 'up':
                                            unawaited(_moveLayer(index, -1));
                                            break;
                                          case 'down':
                                            unawaited(_moveLayer(index, 1));
                                            break;
                                          case 'delete':
                                            setState(() {
                                              _layerMultiSelectMode = true;
                                              _selectedLayerIndices
                                                ..clear()
                                                ..add(index);
                                            });
                                            unawaited(
                                              _deleteMultiSelectedLayers(),
                                            );
                                            break;
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          value: 'rename',
                                          child: Text(tr('sc_rename')),
                                        ),
                                        PopupMenuItem(
                                          value: 'up',
                                          child: Text(tr('sc_moveUp')),
                                        ),
                                        PopupMenuItem(
                                          value: 'down',
                                          child: Text(tr('sc_moveDown')),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(tr('sc_deleteObject')),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 3),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
        ),
        if (!selectionMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 3, 10, 5),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                tr('sc_layerDragHint'),
                style: TextStyle(
                  color: widget.theme.textSecondary.withValues(alpha: 0.75),
                  fontSize: 8,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
