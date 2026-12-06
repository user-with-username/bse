part of '../sc_editor_screen.dart';

mixin _ScEditorTimelineLayerRowsMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildTimelineLayersHeader() {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          const SizedBox(width: 10),
          Icon(
            Icons.layers_outlined,
            size: 15,
            color: widget.theme.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            tr('sc_layersUpper'),
            style: TextStyle(
              color: widget.theme.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr('sc_frameExposure'),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
            ),
          ),
          Text(
            '${_layers.length}',
            style: TextStyle(color: widget.theme.textSecondary, fontSize: 10),
          ),
          IconButton(
            tooltip: tr('sc_addLayerFromSymbol'),
            visualDensity: VisualDensity.compact,
            onPressed: _showAddLayerSheet,
            icon: Icon(Icons.add, size: 19, color: widget.theme.textSecondary),
          ),
          const SizedBox(width: 5),
        ],
      ),
    );
  }

  @override
  Widget _buildTimelineLayerRows() {
    return Expanded(
      child: _layers.isEmpty
          ? Center(
              child: Text(
                tr('sc_noLayersInClip'),
                style: TextStyle(
                  color: widget.theme.textSecondary,
                  fontSize: 12,
                ),
              ),
            )
          : ListView.builder(
              itemCount: _layers.length,
              itemExtent: 48,
              scrollCacheExtent: const ScrollCacheExtent.pixels(288),
              addAutomaticKeepAlives: false,
              itemBuilder: (context, index) {
                final layer = _layers[index];
                final active = index == _selectedLayer;
                final visible = _document!.isLayerVisible(
                  _clipIndex,
                  _frameIndex,
                  index,
                );
                final nestedClipIndex = _document!.movieClipIndexById(
                  layer.symbolId,
                );
                return Material(
                  color: active
                      ? widget.theme.textPrimary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 128,
                          child: Row(
                            children: [
                              const SizedBox(width: 5),
                              SizedBox(
                                width: 16,
                                child: Text(
                                  '${index + 1}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: widget.theme.textSecondary,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 32,
                                  height: 38,
                                ),
                                onPressed: () => _toggleVisibility(index),
                                icon: Icon(
                                  visible
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 15,
                                  color: visible
                                      ? widget.theme.textSecondary
                                      : widget.theme.textSecondary.withValues(
                                          alpha: 0.4,
                                        ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectLayer(index),
                                  onDoubleTap: nestedClipIndex == null
                                      ? null
                                      : () => unawaited(
                                          _activateClip(nestedClipIndex!),
                                        ),
                                  onLongPress: () => _renameLayer(index),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      layer.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: active
                                            ? widget.theme.textPrimary
                                            : widget.theme.textSecondary,
                                        fontSize: 11,
                                        fontWeight: active
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (nestedClipIndex != null)
                                IconButton(
                                  tooltip: tr('sc_animationOpenPart'),
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 22,
                                    height: 32,
                                  ),
                                  onPressed: () => unawaited(
                                    _activateClip(nestedClipIndex!),
                                  ),
                                  icon: Icon(
                                    Icons.chevron_right,
                                    size: 15,
                                    color: widget.theme.textSecondary,
                                  ),
                                ),
                              const SizedBox(width: 3),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            controller: _timelineControllerForLayer(index),
                            scrollDirection: Axis.horizontal,
                            itemCount: _frameCount,
                            itemBuilder: (context, frameIndex) {
                              final hasInstance = _document!.isLayerVisible(
                                _clipIndex,
                                frameIndex,
                                index,
                              );
                              final selectedFrame = frameIndex == _frameIndex;
                              return GestureDetector(
                                onTap: () {
                                  _selectLayer(index);
                                  _selectFrame(frameIndex);
                                },
                                onLongPress: () =>
                                    _toggleLayerVisibilityAtFrame(
                                      index,
                                      frameIndex,
                                    ),
                                child: Container(
                                  width: 42,
                                  margin: const EdgeInsets.only(
                                    right: 2,
                                    top: 3,
                                    bottom: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selectedFrame
                                        ? widget.theme.textPrimary.withValues(
                                            alpha: 0.14,
                                          )
                                        : hasInstance
                                        ? widget.theme.textPrimary.withValues(
                                            alpha: 0.07,
                                          )
                                        : widget.theme.bg.withValues(
                                            alpha: 0.55,
                                          ),
                                    border: Border.all(
                                      color: selectedFrame
                                          ? widget.theme.textPrimary
                                          : widget.theme.border,
                                      width: selectedFrame ? 1.3 : 0.7,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Center(
                                    child: hasInstance
                                        ? Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? widget.theme.textPrimary
                                                  : widget.theme.textSecondary,
                                              shape: BoxShape.circle,
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
