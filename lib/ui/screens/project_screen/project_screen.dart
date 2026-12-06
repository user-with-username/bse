import 'dart:io';

import 'package:bse/core/models/search_manager.dart';
import 'package:bse/core/storage/file_tree_manager.dart';
import 'package:bse/core/storage/workspace_fs.dart';

import '../../../core/models/file_node.dart';

import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/storage/file_cache.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/content_json_manager.dart';
import '../../widgets/file_tile.dart';
import 'project_screen_app_bar.dart';
import '../csv_editor_screen/csv_editor_screen.dart';
import '../sc_editor_screen/sc_editor_screen.dart';

class ProjectScreen extends StatefulWidget {
  final String projectName;
  final String projectDir;
  final AppTheme theme;
  final AppLanguage language;

  const ProjectScreen({
    super.key,
    required this.projectName,
    required this.projectDir,
    required this.theme,
    required this.language,
  });

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen>
    with SingleTickerProviderStateMixin {
  late FileTreeManager _treeManager;
  late SearchManager _searchManager;

  String _displayName = '';

  bool _isLoading = true;
  bool _isDownloading = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late ContentJsonManager _contentManager;

  @override
  void initState() {
    super.initState();

    _treeManager = FileTreeManager(widget.projectDir);
    _searchManager = SearchManager();

    _contentManager = ContentJsonManager(widget.projectDir, WorkspaceFs());

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();

    _loadProjectInfo();
    _loadProjectAssets();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _searchManager.dispose();
    super.dispose();
  }

  Future<void> _loadProjectInfo() async {
    try {
      final title = await _contentManager.getTitle();
      setState(() {
        _displayName = title;
      });
    } catch (e) {
      setState(() {
        _displayName = widget.projectName;
      });
    }
  }

  Future<void> _loadProjectAssets() async {
    setState(() => _isLoading = true);
    await _treeManager.loadAssets();
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  String _formatCount(int number) => _treeManager.formatCount(number);

  void _toggleFolder(String fullPath) {
    _treeManager.toggleFolder(fullPath);
    setState(() {});
  }

  List<FileNode> _getVisibleNodes() => _treeManager.getVisibleNodes();

  void _toggleSearch() {
    _searchManager.toggleSearch();
    if (_searchManager.isSearching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        FocusScope.of(context).requestFocus(_searchManager.searchFocusNode);
      });
    }
    setState(() {});
  }

  void _updateSearch(String value) {
    _searchManager.updateSearch(value);
    setState(() {});
  }

  List<FileNode> _getAllFilesFlat() => _treeManager.getAllFilesFlat();
  List<FileNode> _getSearchResults(String query) =>
      _treeManager.getSearchResults(query);

  Future<void> _handleFileTap(FileNode node) async {
    if (node.isDirectory) {
      _toggleFolder(node.fullPath);
    } else if (node.name.endsWith('.csv')) {
      await _openDownloadedFile(node, (filePath) {
        return CsvEditorScreen(
          fileName: node.name,
          filePath: filePath,
          fullPath: node.fullPath,
          projectDir: widget.projectDir,
          theme: widget.theme,
          language: widget.language,
        );
      });
    } else if (node.name.toLowerCase().endsWith('.sc') &&
        !RegExp(r'_tex\.sc$', caseSensitive: false).hasMatch(node.name)) {
      await _openDownloadedFile(node, (filePath) {
        return ScEditorScreen(
          fileName: node.name,
          filePath: filePath,
          projectDirectoryUri: widget.projectDir,
          fullPath: node.fullPath,
          theme: widget.theme,
          language: widget.language,
        );
      }, extraRemotePaths: _companionScPaths(node.fullPath));
    }
  }

  List<String> _companionScPaths(String fullPath) {
    if (RegExp(r'_tex\.sc$', caseSensitive: false).hasMatch(fullPath))
      return const [];
    if (!fullPath.toLowerCase().endsWith('.sc')) return const [];
    return [
      fullPath.replaceFirst(RegExp(r'\.sc$', caseSensitive: false), '_tex.sc'),
    ];
  }

  bool _isScCompanionName(String candidateName, String mainFileName) {
    final stem = mainFileName.replaceFirst(
      RegExp(r'\.sc$', caseSensitive: false),
      '',
    );
    final escaped = RegExp.escape(stem);
    return RegExp(
      '^$escaped(?:_(?:(?:highres|lowres)_)?tex\\.sc|(?:_lowres)?_\\d+\\.(?:bin|ktx|zktx|sctx))\$',
      caseSensitive: false,
    ).hasMatch(candidateName);
  }

  String _siblingPath(String fullPath, String fileName) {
    final slash = fullPath.lastIndexOf('/');
    return slash < 0
        ? fileName
        : '${fullPath.substring(0, slash + 1)}$fileName';
  }

  Future<void> _clearCachedScCompanions(
    String filePath,
    String mainFileName, {
    Set<String> keepNames = const <String>{},
  }) async {
    final directory = Directory(File(filePath).parent.path);
    if (!await directory.exists()) return;
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.isEmpty
          ? ''
          : entity.uri.pathSegments.last;
      if (_isScCompanionName(name, mainFileName) &&
          !keepNames.contains(name.toLowerCase())) {
        await entity.delete();
      }
    }
  }

  Iterable<FileNode> _remoteScCompanions(FileNode mainNode) {
    final mainDirectory = mainNode.fullPath.contains('/')
        ? mainNode.fullPath.substring(0, mainNode.fullPath.lastIndexOf('/'))
        : '';
    return _getAllFilesFlat().where((candidate) {
      if (candidate.isDirectory) return false;
      final candidateDirectory = candidate.fullPath.contains('/')
          ? candidate.fullPath.substring(0, candidate.fullPath.lastIndexOf('/'))
          : '';
      return candidateDirectory == mainDirectory &&
          _isScCompanionName(candidate.name, mainNode.name);
    });
  }

  Future<void> _openDownloadedFile(
    FileNode node,
    Widget Function(String filePath) builder, {
    List<String> extraRemotePaths = const [],
  }) async {
    if (_isDownloading) return;

    setState(() {
      _isDownloading = true;
    });

    try {
      final workspaceFs = WorkspaceFs();
      String? filePath;
      final isScFile = node.name.toLowerCase().endsWith('.sc');
      final isCsvFile = node.name.toLowerCase().endsWith('.csv');
      final resourceDirectoryUri = isCsvFile
          ? null
          : await _contentManager.resolveResourceDirectoryUri(node.fullPath);
      if (isCsvFile) {
        final legacyDirectoryUri = await _contentManager
            .resolveResourceDirectoryUri(node.fullPath);
        if (legacyDirectoryUri != null &&
            await workspaceFs.exists(legacyDirectoryUri, node.name)) {
          await FileCache.remove('${widget.projectDir}/${node.fullPath}');
        }
      }
      var workspaceResourceDirectoryUri = resourceDirectoryUri;
      var hasWorkspaceCopy =
          resourceDirectoryUri != null &&
          await workspaceFs.exists(resourceDirectoryUri, node.name);

      if (!hasWorkspaceCopy && isScFile) {
        final legacyScDirectoryUri = await _contentManager
            .resolveScDirectoryUri();
        if (legacyScDirectoryUri != null &&
            await workspaceFs.exists(legacyScDirectoryUri, node.name)) {
          workspaceResourceDirectoryUri = legacyScDirectoryUri;
          hasWorkspaceCopy = true;
        }
      }

      if (!hasWorkspaceCopy && isScFile) {
        final legacyRootDirectoryUri = await _contentManager
            .resolveResourceRootDirectoryUri();
        if (legacyRootDirectoryUri != null &&
            await workspaceFs.exists(legacyRootDirectoryUri, node.name)) {
          workspaceResourceDirectoryUri = legacyRootDirectoryUri;
          hasWorkspaceCopy = true;
        }
      }

      if (hasWorkspaceCopy && workspaceResourceDirectoryUri != null) {
        final cacheKey = '${widget.projectDir}/${node.fullPath}';
        filePath = await FileCache.pathFor(cacheKey);
        await workspaceFs.readFile(
          workspaceResourceDirectoryUri,
          node.name,
          filePath,
        );

        if (isScFile) {
          final workspaceEntries = await workspaceFs.list(
            workspaceResourceDirectoryUri,
          );
          final workspaceCompanionNames = workspaceEntries
              .where(
                (entry) =>
                    !entry.isDir && _isScCompanionName(entry.name, node.name),
              )
              .map((entry) => entry.name.toLowerCase())
              .toSet();
          await _clearCachedScCompanions(
            filePath,
            node.name,
            keepNames: workspaceCompanionNames,
          );

          final parentPrefix = node.fullPath.contains('/')
              ? node.fullPath.substring(0, node.fullPath.lastIndexOf('/') + 1)
              : '';
          final copiedNames = <String>{};
          for (final entry in workspaceEntries) {
            if (entry.isDir || !_isScCompanionName(entry.name, node.name)) {
              continue;
            }
            final relativePath = '$parentPrefix${entry.name}';
            final companionPath = await FileCache.pathFor(
              '${widget.projectDir}/$relativePath',
            );
            await workspaceFs.readFile(
              workspaceResourceDirectoryUri,
              entry.name,
              companionPath,
            );
            copiedNames.add(entry.name.toLowerCase());
          }

          for (final candidate in _remoteScCompanions(node)) {
            if (copiedNames.contains(candidate.name.toLowerCase())) continue;
            final relativePath = _siblingPath(node.fullPath, candidate.name);
            final downloadedPath = await ApiClient.downloadFile(
              relativePath,
              projectDir: widget.projectDir,
            );
            if (downloadedPath != null) {
              copiedNames.add(candidate.name.toLowerCase());
            }
          }

          for (final extraPath in extraRemotePaths) {
            final extraName = extraPath.split('/').last;
            if (copiedNames.contains(extraName.toLowerCase())) continue;
            await ApiClient.downloadFile(
              extraPath,
              projectDir: widget.projectDir,
            );
          }
        }
      } else {
        filePath = await ApiClient.downloadFile(
          node.fullPath,
          projectDir: widget.projectDir,
        );
        if (filePath != null && isScFile) {
          await _clearCachedScCompanions(filePath, node.name);
          final downloaded = <String>{};
          for (final candidate in _remoteScCompanions(node)) {
            if (!downloaded.add(candidate.fullPath)) continue;
            await ApiClient.downloadFile(
              candidate.fullPath,
              projectDir: widget.projectDir,
            );
          }
          for (final extraPath in extraRemotePaths) {
            if (downloaded.contains(extraPath)) continue;
            await ApiClient.downloadFile(
              extraPath,
              projectDir: widget.projectDir,
            );
          }
        }
      }
      final resolvedFilePath = filePath;
      if (resolvedFilePath != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => builder(resolvedFilePath)),
        );
      }
    } catch (e) {
      debugPrint('cannot download ${node.name}: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<FileNode> visibleNodes;
    if (_searchManager.isSearching) {
      visibleNodes = _searchManager.searchQuery.isEmpty
          ? _getAllFilesFlat()
          : _getSearchResults(_searchManager.searchQuery);
    } else {
      visibleNodes = _getVisibleNodes();
    }

    final infoSubtitle = _isLoading
        ? '...'
        : '${_formatCount(_treeManager.totalFiles)} files';

    final displayName = _displayName.isNotEmpty
        ? _displayName
        : widget.projectName;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Scaffold(
        backgroundColor: widget.theme.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                ProjectScreenAppBar(
                  projectName: displayName,
                  subtitle: infoSubtitle,
                  theme: widget.theme,
                  language: widget.language,
                  isSearching: _searchManager.isSearching,
                  searchController: _searchManager.searchController,
                  searchFocusNode: _searchManager.searchFocusNode,
                  onSearchToggle: _toggleSearch,
                  onSearchChanged: _updateSearch,
                  onSearchClose: _toggleSearch,
                  onClose: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoading
                      ? Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: widget.theme.textSecondary,
                          ),
                        )
                      : visibleNodes.isEmpty
                      ? Center(
                          child: Text(
                            _searchManager.isSearching
                                ? AppStrings.get('noResults', widget.language)
                                : AppStrings.get(
                                    'selectApkHint',
                                    widget.language,
                                  ),
                            style: TextStyle(
                              color: widget.theme.textSecondary,
                              fontSize: 16,
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: visibleNodes.length,
                          itemBuilder: (context, index) {
                            final node = visibleNodes[index];
                            final isExpanded = _treeManager.expandedPaths
                                .contains(node.fullPath);

                            return FileTile(
                              key: ValueKey(node.fullPath),
                              node: node,
                              isExpanded: isExpanded,
                              theme: widget.theme,
                              onTap: () => _handleFileTap(node),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
