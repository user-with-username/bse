part of '../sc_editor_screen.dart';

mixin _ScEditorClipPickerMixin on _ScEditorScreenStateBase {
  @override
  Future<void> _showClipPickerSheet() async {
    final document = _document;
    if (document == null) return;

    final fpsController = TextEditingController(text: '$_fps');
    final searchController = TextEditingController();
    _ScClipPickerAction? selected;
    try {
      selected = await showModalBottomSheet<_ScClipPickerAction>(
        context: context,
        isScrollControlled: true,
        backgroundColor: widget.theme.surface,
        sheetAnimationStyle: AnimationStyle.noAnimation,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (sheetContext) => SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.68,
            child: Column(
              children: [
                _sheetHeader(tr('sc_chooseClip')),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextField(
                      controller: searchController,
                      style: TextStyle(
                        color: widget.theme.textPrimary,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: tr('sc_searchMovieClips'),
                        hintStyle: TextStyle(color: widget.theme.textSecondary),
                        prefixIcon: Icon(
                          Icons.search,
                          color: widget.theme.textSecondary,
                          size: 18,
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 38,
                          minHeight: 34,
                        ),
                        suffixIconConstraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        suffixIcon: IconButton(
                          tooltip: tr('sc_clearSearch'),
                          visualDensity: VisualDensity.compact,
                          onPressed: searchController.clear,
                          icon: Icon(
                            Icons.close,
                            color: widget.theme.textSecondary,
                            size: 17,
                          ),
                        ),
                        filled: true,
                        fillColor: widget.theme.bg.withValues(alpha: 0.42),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: widget.theme.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: widget.theme.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: widget.theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, color: widget.theme.border),
                Expanded(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: searchController,
                    builder: (context, searchValue, child) {
                      final query = searchValue.text.trim().toLowerCase();

                      final selectableMovieClips = document.libraryMovieClips;
                      final filteredClips = selectableMovieClips
                          .where(
                            (clip) =>
                                query.isEmpty ||
                                clip.name.toLowerCase().contains(query) ||
                                clip.id.toString().contains(query) ||
                                tr('sc_movieClipType')
                                    .toLowerCase()
                                    .contains(query),
                          )
                          .toList(growable: false);
                      final hasAnySelectableItems =
                          selectableMovieClips.isNotEmpty;
                      if (!hasAnySelectableItems) {
                        return Center(
                          child: Text(
                            tr('sc_noMovieClips'),
                            style: TextStyle(color: widget.theme.textSecondary),
                          ),
                        );
                      }
                      if (filteredClips.isEmpty) {
                        return Center(
                          child: Text(
                            tr('sc_noMovieClipsSearch'),
                            style: TextStyle(color: widget.theme.textSecondary),
                          ),
                        );
                      }
                      return ListView.builder(
                        itemCount: filteredClips.length,
                        itemExtent: 68,
                        scrollCacheExtent: const ScrollCacheExtent.pixels(340),
                        addAutomaticKeepAlives: false,
                        itemBuilder: (context, index) {
                          final clip = filteredClips[index];
                          final clipIndex = clip.index;
                          final active = clipIndex == _clipIndex;
                          final frameCount = clip.frameCount;
                          final frameRate = clip.frameRate;
                          return ListTile(
                            leading: Icon(
                              active ? Icons.movie : Icons.movie_outlined,
                              color: widget.theme.textSecondary,
                            ),
                            title: Text(
                              clip.name,
                              style: TextStyle(color: widget.theme.textPrimary),
                            ),
                            subtitle: Text(
                              '${tr('sc_movieClipType')} · ${tr('sc_id')} ${clip.id}  ·  $frameCount ${tr('sc_frames')}  ·  $frameRate ${tr('sc_fpsSuffix')}',
                              style: TextStyle(
                                color: widget.theme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (frameCount > 1)
                                  IconButton(
                                    tooltip: _playing && active
                                        ? tr('sc_stop')
                                        : tr('sc_previewAnimation'),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => Navigator.of(sheetContext)
                                        .pop(
                                          _ScClipPickerAction.preview(
                                            clipIndex,
                                          ),
                                        ),
                                    icon: Icon(
                                      _playing && active
                                          ? Icons.stop_circle_outlined
                                          : Icons.play_circle_outline,
                                      color: widget.theme.textSecondary,
                                    ),
                                  ),
                                if (active)
                                  Icon(
                                    Icons.check,
                                    color: widget.theme.textPrimary,
                                  ),
                              ],
                            ),
                            onTap: () => Navigator.of(sheetContext)
                                .pop(_ScClipPickerAction.preview(clipIndex)),
                          );
                        },
                      );
                    },
                  ),
                ),
                Divider(height: 1, color: widget.theme.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      Text(
                        tr('sc_frameRate'),
                        style: TextStyle(
                          color: widget.theme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 72,
                        child: TextField(
                          controller: fpsController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: widget.theme.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            suffixText: tr('sc_fpsSuffix'),
                            suffixStyle: TextStyle(
                              color: widget.theme.textSecondary,
                              fontSize: 11,
                            ),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                            border: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: widget.theme.border,
                              ),
                            ),
                          ),
                          onSubmitted: (value) {
                            _saveFps(value);
                            fpsController.text = '$_fps';
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          _saveFps(fpsController.text);
                          fpsController.text = '$_fps';
                          Navigator.of(sheetContext).pop();
                        },
                        child: Text(
                          tr('sc_apply'),
                          style: TextStyle(color: widget.theme.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      fpsController.dispose();
      searchController.dispose();
    }

    if (selected == null || !mounted || _saving || _shapeProcessing) return;
    switch (selected.type) {
      case _ScClipPickerActionType.preview:
        await _previewMovieClip(selected.index);
        break;
    }
  }
}
