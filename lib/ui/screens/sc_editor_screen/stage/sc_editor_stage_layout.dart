part of '../sc_editor_screen.dart';

mixin _ScEditorStageLayoutMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildStage() => Container(
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: widget.theme.textPrimary.withValues(alpha: 0.16),
        width: 1,
      ),
    ),
    child: LayoutBuilder(
      builder: (_, stageConstraints) {
        final stageWidth = stageConstraints.maxWidth;
        final stageHeight = stageConstraints.maxHeight;
        if (stageWidth.isFinite &&
            stageHeight.isFinite &&
            stageWidth > 0 &&
            stageHeight > 0) {
          _scheduleStageViewportAspectUpdate(stageWidth / stageHeight);
        }
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: ColoredBox(color: widget.theme.surface),
              ),
            ),
            if (_stageImage != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: LayoutBuilder(
                  builder: (_, constraints) =>
                      _buildStageImageArea(constraints),
                ),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _CheckerPainter(theme: widget.theme)),
                    _buildStageFallback(),
                  ],
                ),
              ),
            if (_playing) _buildStagePlaybackBadge(),
            if (_rendering && !_playing && !_clipLoading)
              _buildStageRenderOverlay(),
            if (_stageImage != null && _stageDiagnostics.hasWarnings)
              _buildStageDiagnosticsBadge(),
            if (_stageImage != null &&
                (_selectedLayer == null || _selectedLayer! >= _layers.length))
              _buildStageSelectionHint(),
            if (_selectedLayer != null && _selectedLayer! < _layers.length)
              _buildStageSelectedObjectBadge(),
            if (_frameCount > 1) _buildStageFrameCounter(),
          ],
        );
      },
    ),
  );
}
