part of '../sc_editor_screen.dart';

mixin _ScEditorNavigationPanelMixin on _ScEditorScreenStateBase {
  @override
  void _toggleDockNavigationPanel(String panel) {
    if (_document == null) return;
    if (panel == 'timeline') {
      _dockFrameLabelController ??= TextEditingController();

      _dockFrameLabelController!.text = (_rendering || _clipLoading)
          ? ''
          : _document!.frameLabel(_clipIndex, _frameIndex);
    } else if (panel == 'add') {
      _prepareAddPanelSymbols();
    }
    _animationStudioOpen = false;
    final opening = _activeDockPanel != panel;
    _setActiveDockPanel(opening ? panel : null);
    if (opening && panel == 'timeline') {
      unawaited(_ensureLayersLoaded());
    }
  }

  @override
  Future<void> _showPropertiesSheet() async {
    if (_document == null) return;
    _toggleDockNavigationPanel('properties');
  }

  @override
  Widget _buildNavigationPanel() {
    final panel = _activeDockPanel;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final panelHeight = (screenHeight * 0.34).clamp(184.0, 286.0).toDouble();
    final title = switch (panel) {
      'add' => tr('sc_addObjectToStage'),
      'properties' => tr('sc_properties'),
      _ => '',
    };
    return RepaintBoundary(
      child: Container(
        height: panelHeight,
        decoration: BoxDecoration(
          color: widget.theme.surface,
          border: Border(top: BorderSide(color: widget.theme.border)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 38,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    if (panel == 'timeline')
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            height: 30,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: widget.theme.bg,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: widget.theme.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildTimelinePanelTabButton(
                                  tab: 0,
                                  label: tr('sc_framesButton'),
                                  icon: Icons.view_timeline_outlined,
                                ),
                                _buildTimelinePanelTabButton(
                                  tab: 1,
                                  label: tr('sc_animationLayers'),
                                  icon: Icons.layers_outlined,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: widget.theme.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 30,
                        height: 30,
                      ),
                      onPressed: () => _setActiveDockPanel(null),
                      icon: Icon(
                        Icons.close,
                        size: 17,
                        color: widget.theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: widget.theme.border),
            Expanded(
              child: Material(
                type: MaterialType.transparency,
                child: (_clipLoading || _shapeProcessing) && panel != 'add'
                    ? Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: widget.theme.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Text(
                              tr('sc_editorBusy'),
                              style: TextStyle(
                                color: widget.theme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      )
                    : switch (panel) {
                        'timeline' =>
                          _timelinePanelTab == 0
                              ? _buildTimelinePanel(
                                  frameLabelController:
                                      _dockFrameLabelController ??=
                                          TextEditingController(),
                                )
                              : _document == null
                              ? const SizedBox.shrink()
                              : _layersLoading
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
                              : _buildAnimationLayersTab(
                                  _document!,
                                  _selectedLayer ?? -1,
                                ),
                        'add' => _buildAddLayerPanelContent(),
                        'properties' => SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_selectedLayer == null ||
                                  _selectedLayer! >= _layers.length)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Text(
                                      tr('sc_selectObjectHint'),
                                      style: TextStyle(
                                        color: widget.theme.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                _buildPropertiesContent(),
                            ],
                          ),
                        ),
                        _ => const SizedBox.shrink(),
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelinePanelTabButton({
    required int tab,
    required String label,
    required IconData icon,
  }) {
    final active = _timelinePanelTab == tab;
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: () {
        if (_timelinePanelTab == tab) return;
        setState(() => _timelinePanelTab = tab);
        if (tab == 1) unawaited(_ensureLayersLoaded());
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? widget.theme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: active ? Border.all(color: widget.theme.border) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active
                  ? widget.theme.textPrimary
                  : widget.theme.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active
                    ? widget.theme.textPrimary
                    : widget.theme.textSecondary,
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
