part of '../sc_editor_screen.dart';

double _scAnimationStudioPanelHeight(BuildContext context) {
  final screenHeight = MediaQuery.sizeOf(context).height;
  return (screenHeight * 0.34)
      .clamp(
        math.min(208.0, screenHeight * 0.25),
        math.min(292.0, screenHeight * 0.42),
      )
      .toDouble();
}

mixin _ScEditorAnimationStudioPanelMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildAnimationStudioPanel() {
    final document = _document;
    final selectedLayer = _selectedLayer;
    if (document == null ||
        selectedLayer == null ||
        selectedLayer < 0 ||
        selectedLayer >= _layers.length) {
      return Container(
        height: _scAnimationStudioPanelHeight(context),
        decoration: BoxDecoration(
          color: widget.theme.surface,
          border: Border(top: BorderSide(color: widget.theme.border)),
        ),
        alignment: Alignment.center,
        child: Text(
          tr('sc_animationSelectLayer'),
          style: TextStyle(color: widget.theme.textSecondary, fontSize: 11),
        ),
      );
    }
    final layerName = _layers[selectedLayer].name;
    final panelHeight = _scAnimationStudioPanelHeight(context);
    return Container(
      height: panelHeight,
      decoration: BoxDecoration(
        color: widget.theme.surface,
        border: Border(top: BorderSide(color: widget.theme.border)),
      ),
      child: Column(
        children: [
          _buildAnimationStudioHeader(layerName),
          Divider(height: 1, color: widget.theme.border),
          Expanded(
            child: _animationTab == 0
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(9, 6, 9, 4),
                    child: _buildAnimationTrackControls(
                      document,
                      selectedLayer,
                    ),
                  )
                : _buildAnimationPoseTab(document, selectedLayer),
          ),
          _buildAnimationStudioFooter(),
        ],
      ),
    );
  }
}
