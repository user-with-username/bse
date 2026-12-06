import 'dart:io';
import 'dart:typed_data';

import 'package:bse/core/models/search_manager.dart';
import 'package:bse/core/storage/file_tree_manager.dart';
import 'package:bse/core/storage/workspace_fs.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/models/file_node.dart';

import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/storage/file_cache.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/content_json_manager.dart';
import '../../widgets/file_tile.dart';
import 'file_tree_actions.dart';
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
  DateTime? _lastBackAt;
  bool _allowProjectPop = false;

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
    try {
      await _reloadTree();
    } catch (e) {
      debugPrint('Cannot load project assets: $e');
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _reloadTree() async {
    var localFiles = const <String>[];
    var localDirectories = const <String>[];
    try {
      final entries = await _contentManager.listResourceEntries();
      localFiles = entries.files;
      localDirectories = entries.directories;
    } catch (e) {
      debugPrint('Cannot list local project files: $e');
    }
    await _treeManager.loadAssets(
      localFiles: localFiles,
      localDirectories: localDirectories,
    );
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

  void _handleSystemBack() {
    if (_searchManager.isSearching) {
      _toggleSearch();
      return;
    }
    final now = DateTime.now();
    final last = _lastBackAt;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      _lastBackAt = null;
      _popProjectRoute();
      return;
    }
    _lastBackAt = now;
    _showMessage(AppStrings.get('projectExitHint', widget.language));
  }

  void _popProjectRoute() {
    if (!mounted || _allowProjectPop) return;
    setState(() => _allowProjectPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  List<FileNode> _getAllFilesFlat() => _treeManager.getAllFilesFlat();
  List<FileNode> _getSearchResults(String query) =>
      _treeManager.getSearchResults(query);

  String _parentPath(String fullPath) {
    final slash = fullPath.lastIndexOf('/');
    return slash < 0 ? '' : fullPath.substring(0, slash);
  }

  String _folderPathFor(FileNode? node) {
    if (node == null) return '';
    return node.isDirectory ? node.fullPath : _parentPath(node.fullPath);
  }

  String _joinPath(String folderPath, String name) =>
      folderPath.isEmpty ? name : '$folderPath/$name';

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted || message.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.info_outline_rounded,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: widget.theme.surface,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: widget.theme.border),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
  }

  Future<void> _openTreeActions({FileNode? node}) async {
    final action = await showFileTreeActionsSheet(
      context: context,
      theme: widget.theme,
      language: widget.language,
      isFile: node?.isFile ?? false,
      title: node?.name,
    );
    if (action == null || !mounted) return;

    switch (action) {
      case FileTreeAction.importFiles:
        await _importFiles(_folderPathFor(node));
        break;
      case FileTreeAction.createFile:
        await _createEmptyFile(_folderPathFor(node));
        break;
      case FileTreeAction.createFolder:
        await _createFolder(_folderPathFor(node));
        break;
      case FileTreeAction.replaceFile:
        if (node != null && node.isFile) await _replaceFile(node);
        break;
      case FileTreeAction.delete:
        if (node != null) await _deleteNode(node);
        break;
    }
  }

  Future<void> _deleteNode(FileNode node) async {
    final confirmed = await confirmFileTreeDelete(
      context: context,
      theme: widget.theme,
      language: widget.language,
      name: node.name,
      isDirectory: node.isDirectory,
    );
    if (!confirmed || !mounted) return;

    final isLocal = await _contentManager.isLocalResourcePath(
      node.fullPath,
    );
    if (!isLocal) {
      if (!mounted) return;
      _showMessage(
        AppStrings.get('treeDeleteRemoteBlocked', widget.language),
        isError: true,
      );
      return;
    }

    try {
      await _contentManager.deleteResourceEntry(node.fullPath);
      _treeManager.expandedPaths.removeWhere(
        (path) => path == node.fullPath || path.startsWith('${node.fullPath}/'),
      );
      await _refreshTreeAfterMutation(_parentPath(node.fullPath));
      if (!mounted) return;
      _showMessage(
        AppStrings.get(
          'treeDeleted',
          widget.language,
          args: [node.name],
        ),
      );
    } catch (e) {
      debugPrint('Cannot delete ${node.fullPath}: $e');
      if (!mounted) return;
      _showMessage(
        AppStrings.get('treeDeleteFailed', widget.language),
        isError: true,
      );
    }
  }

  Future<void> _importFiles(String folderPath) async {
    final result = await _pickDeviceFiles(allowMultiple: true);
    if (result == null || result.files.isEmpty || !mounted) return;

    final fs = WorkspaceFs();
    var imported = 0;
    final failed = <String>[];

    for (final picked in result.files) {
      final name = picked.name.trim();
      if (name.isEmpty) continue;
      final relativePath = _joinPath(folderPath, name);
      try {
        final directoryUri = await _contentManager.ensureResourceDirectoryUri(
          relativePath,
        );
        final localPath = picked.path;
        if (localPath != null) {
          await fs.writeFile(directoryUri, name, localPath);
        } else if (picked.bytes != null) {
          await fs.write(directoryUri, name, picked.bytes!);
        } else {
          throw StateError('No data for $name');
        }
        imported++;
      } catch (e) {
        debugPrint('Cannot import $name: $e');
        failed.add(name);
      }
    }

    if (!mounted) return;
    await _refreshTreeAfterMutation(folderPath);
    if (!mounted) return;

    if (imported == 0) {
      _showMessage(
        AppStrings.get('treeImportFailed', widget.language),
        isError: true,
      );
    } else if (failed.isEmpty) {
      _showMessage(
        AppStrings.get(
          'treeImported',
          widget.language,
          args: ['$imported'],
        ),
      );
    } else {
      _showMessage(
        AppStrings.get(
          'treeImportedPartial',
          widget.language,
          args: ['$imported', '${failed.length}'],
        ),
        isError: true,
      );
    }
  }

  Future<void> _replaceFile(FileNode node) async {
    final result = await _pickDeviceFiles(allowMultiple: false);
    if (result == null || result.files.isEmpty || !mounted) return;

    final picked = result.files.single;
    try {
      final directoryUri = await _contentManager.ensureResourceDirectoryUri(
        node.fullPath,
      );
      final fs = WorkspaceFs();
      final localPath = picked.path;
      if (localPath != null) {
        await fs.writeFile(directoryUri, node.name, localPath);
      } else if (picked.bytes != null) {
        await fs.write(directoryUri, node.name, picked.bytes!);
      } else {
        throw StateError('No data for ${node.name}');
      }
      await _refreshTreeAfterMutation(_parentPath(node.fullPath));
      if (!mounted) return;
      _showMessage(
        AppStrings.get(
          'treeReplaced',
          widget.language,
          args: [node.name],
        ),
      );
    } catch (e) {
      debugPrint('Cannot replace ${node.name}: $e');
      if (!mounted) return;
      _showMessage(
        AppStrings.get('treeImportFailed', widget.language),
        isError: true,
      );
    }
  }

  Future<void> _createEmptyFile(String folderPath) async {
    final name = await showFileTreeNameDialog(
      context: context,
      theme: widget.theme,
      language: widget.language,
      title: AppStrings.get('treeCreateFile', widget.language),
      hint: AppStrings.get('treeNewFileName', widget.language),
      confirmLabel: AppStrings.get('sc_create', widget.language),
    );
    if (name == null || !mounted) return;

    final relativePath = _joinPath(folderPath, name);
    try {
      final directoryUri = await _contentManager.ensureResourceDirectoryUri(
        relativePath,
      );
      await WorkspaceFs().write(directoryUri, name, Uint8List(0));
      await _refreshTreeAfterMutation(folderPath);
      if (!mounted) return;
      _showMessage(
        AppStrings.get(
          'treeFileCreated',
          widget.language,
          args: [name],
        ),
      );
    } catch (e) {
      debugPrint('Cannot create file $name: $e');
      if (!mounted) return;
      _showMessage(
        AppStrings.get('treeCreateFailed', widget.language),
        isError: true,
      );
    }
  }

  Future<void> _createFolder(String folderPath) async {
    final name = await showFileTreeNameDialog(
      context: context,
      theme: widget.theme,
      language: widget.language,
      title: AppStrings.get('treeCreateFolder', widget.language),
      hint: AppStrings.get('treeNewFolderName', widget.language),
      confirmLabel: AppStrings.get('sc_create', widget.language),
    );
    if (name == null || !mounted) return;

    final relativePath = _joinPath(folderPath, name);
    try {
      await _contentManager.ensureResourceFolderUri(relativePath);
      await _refreshTreeAfterMutation(folderPath);
      if (!mounted) return;
      _showMessage(
        AppStrings.get(
          'treeFolderCreated',
          widget.language,
          args: [name],
        ),
      );
    } catch (e) {
      debugPrint('Cannot create folder $name: $e');
      if (!mounted) return;
      _showMessage(
        AppStrings.get('treeCreateFailed', widget.language),
        isError: true,
      );
    }
  }

  Future<FilePickerResult?> _pickDeviceFiles({
    required bool allowMultiple,
  }) async {
    try {
      return await FilePicker.platform.pickFiles(
        allowMultiple: allowMultiple,
        withData: false,
      );
    } catch (e) {
      debugPrint('Cannot pick files: $e');
      if (mounted) {
        _showMessage(
          AppStrings.get('treePickFilesFailed', widget.language),
          isError: true,
        );
      }
      return null;
    }
  }

  Future<void> _refreshTreeAfterMutation(String folderPath) async {
    if (folderPath.isNotEmpty) {
      var current = '';
      for (final part in folderPath.split('/')) {
        current = current.isEmpty ? part : '$current/$part';
        _treeManager.expandedPaths.add(current);
      }
    }
    try {
      await _reloadTree();
    } catch (e) {
      debugPrint('Cannot refresh project tree: $e');
    }
    if (mounted) setState(() {});
  }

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
    if (RegExp(r'_tex\.sc$', caseSensitive: false).hasMatch(fullPath)) {
      return const [];
    }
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
        if (filePath == null && isCsvFile) {
          final localDirectoryUri = await _contentManager
              .resolveResourceDirectoryUri(node.fullPath);
          if (localDirectoryUri != null &&
              await workspaceFs.exists(localDirectoryUri, node.name)) {
            final cacheKey = '${widget.projectDir}/${node.fullPath}';
            filePath = await FileCache.pathFor(cacheKey);
            await workspaceFs.readFile(localDirectoryUri, node.name, filePath);
          }
        }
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

    return PopScope(
      canPop: _allowProjectPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: FadeTransition(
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
                    onMenuPressed: () => _openTreeActions(),
                    onClose: _popProjectRoute,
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
                                  ? AppStrings.get(
                                      'noResults',
                                      widget.language,
                                    )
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
                                onLongPress: () => _openTreeActions(node: node),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
