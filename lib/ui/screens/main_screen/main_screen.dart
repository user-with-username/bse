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
    with SingleTickerProviderStateMixin {
  final _state = MainState();
  late AnimationController _anim;
  late final ScrollController _scrollController;

  List<String> _projects = [];
  bool _isLoading = false;
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _state.finishThemeChange());
        _anim.reset();
      }
    });

    _loadProjects();
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() => _isLoading = true);
    final items = await WorkspaceManager.listProjects();
    if (!mounted) return;

    setState(() {
      _projects = items;
      _isLoading = false;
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

  Widget _buildView(AppTheme theme) {
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;

    final layoutResult = CanvasLayout.build(
      size: size,
      padding: padding,
      language: _state.language,
      workspacePath: WorkspaceManager.workspacePath,
      projects: _projects,
      isLoading: _isLoading,
      scrollOffset: _scrollOffset,
    );

    return Scaffold(
      backgroundColor: theme.bg,
      body: Stack(
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: AppPainter(
              theme: theme,
              components: layoutResult.components,
              firstProjectY: layoutResult.firstProjectY,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            reverseDuration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: _state.isDialogOpen
                ? SettingsDialog(
                    key: const ValueKey('dialog_open'),
                    theme: theme,
                    language: _state.language,
                    contentWidth: size.width - 48,
                    onClose: () => setState(() => _state.isDialogOpen = false),
                    onThemeToggle: _onThemeTap,
                    onLanguageToggle: () =>
                        setState(() => _state.switchLanguage()),
                    onWorkspaceChanged: _loadProjects,
                  )
                : const SizedBox.shrink(key: ValueKey('dialog_closed')),
          ),
        ],
      ),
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
          final begin = Offset(1.0, -1.0);
          final end = Offset.zero;

          final offsetAnimation = Tween<Offset>(begin: begin, end: end).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          );

          final scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          );

          final fadeAnimation = Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));

          if (secondaryAnimation.status == AnimationStatus.forward) {
            return SlideTransition(
              position: offsetAnimation,
              child: ScaleTransition(
                scale: scaleAnimation,
                child: FadeTransition(opacity: fadeAnimation, child: child),
              ),
            );
          }

          final closeOffset =
              Tween<Offset>(
                begin: Offset.zero,
                end: const Offset(0.3, -0.3),
              ).animate(
                CurvedAnimation(
                  parent: secondaryAnimation,
                  curve: Curves.easeInCubic,
                ),
              );

          final closeScale = Tween<double>(begin: 1.0, end: 0.5).animate(
            CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.easeInCubic,
            ),
          );

          final closeFade = Tween<double>(begin: 1.0, end: 0.0).animate(
            CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeIn),
          );

          return SlideTransition(
            position: closeOffset,
            child: ScaleTransition(
              scale: closeScale,
              child: FadeTransition(opacity: closeFade, child: child),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.of(context).padding;
    final width = MediaQuery.of(context).size.width - 48;
    final path = WorkspaceManager.workspacePath;
    final hasWorkspace = path != null && path.isNotEmpty;

    return Scaffold(
      body: Stack(
        children: [
          _buildView(_state.theme),
          if (_state.isThemeChanging)
            AnimatedBuilder(
              animation: _anim,
              builder: (context, child) {
                return ClipPath(
                  clipper: CircularRevealClipper(
                    center: _state.touchPoint,
                    fraction: CurvedAnimation(
                      parent: _anim,
                      curve: Curves.easeInOutCubic,
                    ).value,
                  ),
                  child: _buildView(_state.nextTheme),
                );
              },
            ),
          if (!_state.isDialogOpen)
            ClicksLayer(
              padding: padding,
              width: width,
              projects: _projects,
              hasWorkspace: hasWorkspace,
              onSettingsTap: () => setState(() => _state.isDialogOpen = true),
              onNewProjectTap: _onNewProject,
              onProjectTap: _navigateToProject,
              scrollController: _scrollController,
            ),
        ],
      ),
    );
  }
}
