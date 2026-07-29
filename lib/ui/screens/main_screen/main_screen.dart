import 'package:bse/ui/screens/project_screen/project_screen.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/strings.dart';
import '../../../core/storage/workspace_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/circular_reveal_clipper.dart';
import '../../canvas/app_painter.dart';
import '../../widgets/settings_dialog.dart';
import '../../widgets/new_project_dialog/new_project_dialog.dart';

import '../../state/main_state.dart';
import 'canvas_layout.dart';
import 'clicks_layer.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with TickerProviderStateMixin {
  final _state = MainState();
  late AnimationController _anim;
  late AnimationController _dialogAnim;

  List<String> _projects = [];
  bool _isLoading = false;

  CanvasLayoutResult? _cachedLayoutResult;
  Size? _cachedSize;
  EdgeInsets? _cachedPadding;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _dialogAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _state.finishThemeChange());
        _anim.reset();
      }
    });

    _loadProjects();
  }

  @override
  void dispose() {
    _anim.dispose();
    _dialogAnim.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() => _isLoading = true);
    final items = await WorkspaceManager.listProjects();
    if (!mounted) return;

    setState(() {
      _projects = items;
      _isLoading = false;
      _cachedLayoutResult = null;
    });
  }

  void _onThemeTap(TapDownDetails details) {
    if (_state.isThemeChanging) return;
    _state.startThemeChange(details.globalPosition);
    setState(() {});
    _anim.forward(from: 0.0);
  }

  Future<void> _onNewProject() async {
    final path = WorkspaceManager.workspacePath;

    if (path == null || path.isEmpty) {
      final newPath = await WorkspaceManager.pickAndSaveWorkspace();
      if (newPath == null) return;

      await _loadProjects();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.get(
              'workspaceSelected',
              _state.language,
              args: [newPath],
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      _showCreateProjectDialog();
    } else {
      _showCreateProjectDialog();
    }
  }

  void _showCreateProjectDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'NewProjectDialog',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (context, anim1, anim2) {
        return NewProjectDialog(
          theme: _state.theme,
          language: _state.language,
          onProjectCreated: _loadProjects,
          onProjectOpened: _navigateToProject,
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return FadeTransition(opacity: anim1, child: child);
      },
    );
  }

  void _toggleDialog(bool open) {
    setState(() {
      _state.isDialogOpen = open;
    });
    if (open) {
      _dialogAnim.forward(from: 0.0);
    } else {
      _dialogAnim.reverse(from: 1.0);
    }
  }

  CanvasLayoutResult _getLayoutResult(Size size, EdgeInsets padding) {
    if (_cachedLayoutResult != null && 
        _cachedSize == size && 
        _cachedPadding == padding) {
      return _cachedLayoutResult!;
    }
    
    _cachedSize = size;
    _cachedPadding = padding;
    _cachedLayoutResult = CanvasLayout.build(
      size: size,
      padding: padding,
      language: _state.language,
      workspacePath: WorkspaceManager.workspacePath,
      isLoading: _isLoading,
    );
    return _cachedLayoutResult!;
  }

  Widget _buildContent(AppTheme theme) {
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;
    
    final layoutResult = _getLayoutResult(size, padding);

    return CustomPaint(
      size: Size.infinite,
      painter: AppPainter(
        theme: theme,
        components: layoutResult.components,
        firstProjectY: layoutResult.listTopY,
      ),
    );
  }

  Widget _buildFullContent(AppTheme theme) {
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;
    final width = size.width - 48;
    final path = WorkspaceManager.workspacePath;
    final hasWorkspace = path != null && path.isNotEmpty;

    final layoutResult = _getLayoutResult(size, padding);

    return Stack(
      children: [
        _buildContent(theme),

        ClicksLayer(
          padding: padding,
          width: width,
          theme: theme,
          projects: _projects,
          hasWorkspace: hasWorkspace,
          isLoading: _isLoading,
          listTopY: layoutResult.listTopY,
          onSettingsTap: () => _toggleDialog(true),
          onNewProjectTap: _onNewProject,
          onProjectTap: _navigateToProject,
          language: _state.language,
        ),

        if (_state.isDialogOpen)
          AnimatedBuilder(
            animation: _dialogAnim,
            builder: (context, child) {
              return Container(
                color: Colors.black.withOpacity(0.5 * _dialogAnim.value),
                child: child,
              );
            },
            child: Center(
              child: SettingsDialog(
                key: const ValueKey('settings_dialog'),
                theme: theme,
                language: _state.language,
                contentWidth: size.width - 48,
                onClose: () => _toggleDialog(false),
                onThemeToggle: _onThemeTap,
                onLanguageToggle: () =>
                    setState(() => _state.switchLanguage()),
                onWorkspaceChanged: _loadProjects,
              ),
            ),
          ),
      ],
    );
  }

  void _navigateToProject(String name) async {
    final projectDir = await WorkspaceManager.getProjectPath(name);
    final version = await WorkspaceManager.getProjectVersion(name);

    if (!mounted) return;

    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) => ProjectScreen(
          projectName: name,
          projectVersion: version ?? 'unknown version',
          projectDir: projectDir ?? '',
          theme: _state.theme,
          language: _state.language,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(1.0, 0.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _state.theme.bg,
      body: Stack(
        children: [
          _buildFullContent(_state.theme),

          if (_state.isThemeChanging)
            AnimatedBuilder(
              animation: _anim,
              builder: (context, child) {
                final fraction = CurvedAnimation(
                  parent: _anim,
                  curve: Curves.easeInOutCubic,
                ).value;

                return ClipPath(
                  clipper: CircularRevealClipper(
                    center: _state.touchPoint,
                    fraction: fraction,
                  ),
                  child: _buildFullContent(_state.nextTheme),
                );
              },
            ),
        ],
      ),
    );
  }
}