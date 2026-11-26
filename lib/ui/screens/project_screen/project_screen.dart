import 'package:bse/core/models/search_manager.dart';
import 'package:bse/core/storage/file_tree_manager.dart';
import 'package:bse/core/storage/workspace_fs.dart';

import '../../../core/models/file_node.dart';

import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/content_json_manager.dart';
import '../../widgets/file_tile.dart';
import 'project_screen_app_bar.dart';
import '../csv_editor_screen/csv_editor_screen.dart';
import '../sc_editor_screen/sc_editor_screen.dart';

class ProjectScreen extends StatefulWidget {
  final String projectName;
  final String projectVersion;
  final String projectDir;
  final AppTheme theme;
  final AppLanguage language;

  const ProjectScreen({
    super.key,
    required this.projectName,
    required this.projectVersion,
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
  String _gameVersion = '';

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
      final version = await _contentManager.getGameVersion();
      setState(() {
        _displayName = title;
        _gameVersion = version;
      });
    } catch (e) {
      setState(() {
        _displayName = widget.projectName;
        _gameVersion = widget.projectVersion;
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
    } else if (node.name.endsWith('.sc')) {
      await _openDownloadedFile(
        node,
        (filePath) {
          return ScEditorScreen(
            fileName: node.name,
            filePath: filePath,
            theme: widget.theme,
            language: widget.language,
          );
        },
        extraRemotePaths: _companionScPaths(node.fullPath),
      );
    }
  }

  List<String> _companionScPaths(String fullPath) {
    if (fullPath.endsWith('_tex.sc')) return const [];
    if (!fullPath.endsWith('.sc')) return const [];
    return [fullPath.replaceFirst(RegExp(r'\.sc$'), '_tex.sc')];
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
      for (final extraPath in extraRemotePaths) {
        await ApiClient.downloadFile(
          extraPath,
          projectDir: widget.projectDir,
        );
      }

      final filePath = await ApiClient.downloadFile(
        node.fullPath,
        projectDir: widget.projectDir,
      );

      if (filePath != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => builder(filePath)),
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

    final versionDisplay = _gameVersion.isNotEmpty
        ? _gameVersion
        : widget.projectVersion;
    final infoSubtitle = _isLoading
        ? '...'
        : '$versionDisplay | ${_formatCount(_treeManager.totalFiles)} files';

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
