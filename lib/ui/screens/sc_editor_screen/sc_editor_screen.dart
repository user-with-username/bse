import 'dart:ui' as ui;

import 'package:bse/core/constants/strings.dart';
import 'package:bse/core/editor/base_editor.dart';
import 'package:bse/core/sc/sc_flash.dart';
import 'package:bse/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class ScEditorScreen extends BaseEditor {
  const ScEditorScreen({
    super.key,
    required super.fileName,
    required super.filePath,
    required super.theme,
    required super.language,
  });

  @override
  State<ScEditorScreen> createState() => _ScEditorScreenState();
}

class _ScEditorScreenState extends BaseEditorState<ScEditorScreen> {
  ScFlashDocument? _document;
  String _query = '';
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;
  final Map<int, Future<ui.Image>> _imageCache = {};

  @override
  Future<void> open() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final document = await Future(
        () => ScFlashDocument.open(widget.filePath),
      );
      if (!mounted) {
        document.close();
        return;
      }
      setState(() {
        _document = document;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  void edit(EditIntent intent) {}

  @override
  Future<void> save() async {}

  @override
  void dispose() {
    _searchController.dispose();
    _document?.close();
    super.dispose();
  }

  List<ScSpriteInfo> get _visibleSprites {
    final sprites = _document?.sprites ?? const <ScSpriteInfo>[];
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return sprites;
    return sprites
        .where((sprite) => sprite.name.toLowerCase().contains(query))
        .toList();
  }

  Future<ui.Image> _imageFor(ScSpriteInfo sprite) {
    return _imageCache.putIfAbsent(
      sprite.index,
      () => _document!.decodeSprite(sprite.index),
    );
  }

  void _toggleSearch() {
    setState(() {
      _isSearchVisible = !_isSearchVisible;
      if (!_isSearchVisible) {
        _query = '';
        _searchController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sprites = _visibleSprites;
    return Scaffold(
      backgroundColor: widget.theme.bg,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _isSearchVisible
                          ? TextField(
                              controller: _searchController,
                              autofocus: true,
                              style: TextStyle(
                                color: widget.theme.textPrimary,
                                fontSize: 16,
                              ),
                              decoration: InputDecoration(
                                hintText: AppStrings.get(
                                  'sc_searchHint',
                                  widget.language,
                                ),
                                hintStyle: TextStyle(
                                  color: widget.theme.textSecondary,
                                ),
                                border: InputBorder.none,
                              ),
                              onChanged: (value) =>
                                  setState(() => _query = value),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  widget.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: widget.theme.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isLoading
                                      ? AppStrings.get(
                                          'sc_loading',
                                          widget.language,
                                        )
                                      : AppStrings.get(
                                          'sc_spritesCount',
                                          widget.language,
                                          args: ['${sprites.length}'],
                                        ),
                                  style: TextStyle(
                                    color: widget.theme.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    IconButton(
                      icon: Icon(
                        _isSearchVisible ? Icons.close : Icons.search,
                        color: widget.theme.textSecondary,
                      ),
                      onPressed: isLoading ? null : _toggleSearch,
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: widget.theme.textSecondary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: _buildBody(sprites)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(List<ScSpriteInfo> sprites) {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: widget.theme.textSecondary),
      );
    }
    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(color: widget.theme.textSecondary),
          ),
        ),
      );
    }
    if (sprites.isEmpty) {
      return Center(
        child: Text(
          AppStrings.get('sc_noSprites', widget.language),
          style: TextStyle(color: widget.theme.textSecondary),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 160,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemCount: sprites.length,
      itemBuilder: (context, index) {
        final sprite = sprites[index];
        return _SpriteTile(
          sprite: sprite,
          theme: widget.theme,
          imageFuture: _imageFor(sprite),
          onTap: () => _openPreview(sprite),
        );
      },
    );
  }

  void _openPreview(ScSpriteInfo sprite) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: widget.theme.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  sprite.name,
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${sprite.width}×${sprite.height}',
                  style: TextStyle(color: widget.theme.textSecondary),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 320,
                    maxHeight: 320,
                  ),
                  child: FutureBuilder<ui.Image>(
                    future: _imageFor(sprite),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const SizedBox(
                          height: 120,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return RawImage(
                        image: snapshot.data,
                        filterQuality: FilterQuality.none,
                        fit: BoxFit.contain,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SpriteTile extends StatelessWidget {
  final ScSpriteInfo sprite;
  final AppTheme theme;
  final Future<ui.Image> imageFuture;
  final VoidCallback onTap;

  const _SpriteTile({
    required this.sprite,
    required this.theme,
    required this.imageFuture,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.border),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Expanded(
              child: FutureBuilder<ui.Image>(
                future: imageFuture,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  return ColoredBox(
                    color: const Color(0x22000000),
                    child: RawImage(
                      image: snapshot.data,
                      filterQuality: FilterQuality.none,
                      fit: BoxFit.contain,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              sprite.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.textPrimary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
