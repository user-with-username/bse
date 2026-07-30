import '../../../core/models/file_node.dart';
import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/storage/content_json_manager.dart';
import '../../widgets/file_tile.dart';
import 'project_screen_app_bar.dart';
import '../csv_editor_screen/csv_editor_screen.dart';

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
  List<FileNode> _rootNodes = [];
  final Set<String> _expandedPaths = {};
  bool _isLoading = true;
  int _totalFiles = 0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  bool _isDownloading = false;
  String _displayName = '';
  String _gameVersion = '';
  late ContentJsonManager _contentManager;

  bool _isSearching = false;
  String _searchQuery = '';
  late TextEditingController _searchController;
  late FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();

    _contentManager = ContentJsonManager(widget.projectDir);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();

    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();

    _loadProjectInfo();
    _loadProjectAssets();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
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
    final rawPaths = await ApiClient.fetchProjectAssets();
    if (!mounted) return;

    _totalFiles = rawPaths.length;
    _rootNodes = FileNode.buildTree(rawPaths);

    setState(() => _isLoading = false);
  }

  String _formatCount(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]} ',
    );
  }

  void _toggleFolder(String fullPath) {
    setState(() {
      if (_expandedPaths.contains(fullPath)) {
        _expandedPaths.remove(fullPath);
      } else {
        _expandedPaths.add(fullPath);
      }
    });
  }

  List<FileNode> _getVisibleNodes() {
    final List<FileNode> visible = [];

    void traverse(List<FileNode> nodes) {
      for (final node in nodes) {
        visible.add(node);
        if (node.isDirectory && _expandedPaths.contains(node.fullPath)) {
          traverse(node.children);
        }
      }
    }

    traverse(_rootNodes);
    return visible;
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchQuery = '';
        _searchController.clear();
      } else {
        _searchController.clear();
        _searchQuery = '';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          FocusScope.of(context).requestFocus(_searchFocusNode);
        });
      }
    });
  }

  void _updateSearch(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  List<FileNode> _getAllFilesFlat() {
    final List<FileNode> results = [];
    void traverse(List<FileNode> nodes) {
      for (final node in nodes) {
        if (node.isFile) {
          results.add(
            FileNode(
              name: node.name,
              fullPath: node.fullPath,
              isDirectory: false,
              children: const [],
              depth: 0,
            ),
          );
        }
        if (node.isDirectory) {
          traverse(node.children);
        }
      }
    }

    traverse(_rootNodes);
    return results;
  }

  List<FileNode> _getSearchResults(String query) {
    if (query.isEmpty) return [];
    final List<FileNode> results = [];
    final lowerQuery = query.toLowerCase();
    void traverse(List<FileNode> nodes) {
      for (final node in nodes) {
        if (node.isFile && node.name.toLowerCase().contains(lowerQuery)) {
          results.add(
            FileNode(
              name: node.name,
              fullPath: node.fullPath,
              isDirectory: false,
              children: const [],
              depth: 0,
            ),
          );
        }
        if (node.isDirectory) {
          traverse(node.children);
        }
      }
    }

    traverse(_rootNodes);
    return results;
  }

  Future<void> _handleFileTap(FileNode node) async {
    if (node.isDirectory) {
      _toggleFolder(node.fullPath);
    } else if (node.name.endsWith('.csv')) {
      if (_isDownloading) return;

      setState(() {
        _isDownloading = true;
      });

      try {
        final filePath = await ApiClient.downloadFile(node.fullPath);
        if (filePath != null && mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CsvEditorScreen(
                fileName: node.name,
                filePath: filePath,
                fullPath: node.fullPath,
                projectDir: widget.projectDir,
                theme: widget.theme,
                language: widget.language,
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('cannot download csv: $e');
      } finally {
        if (mounted) {
          setState(() {
            _isDownloading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<FileNode> visibleNodes;
    if (_isSearching) {
      visibleNodes = _searchQuery.isEmpty
          ? _getAllFilesFlat()
          : _getSearchResults(_searchQuery);
    } else {
      visibleNodes = _getVisibleNodes();
    }

    final versionDisplay = _gameVersion.isNotEmpty
        ? _gameVersion
        : widget.projectVersion;
    final infoSubtitle = _isLoading
        ? '...'
        : '$versionDisplay | ${_formatCount(_totalFiles)} files';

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
                  isSearching: _isSearching,
                  searchController: _searchController,
                  searchFocusNode: _searchFocusNode,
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
                            _isSearching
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
                            final isExpanded = _expandedPaths.contains(
                              node.fullPath,
                            );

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
