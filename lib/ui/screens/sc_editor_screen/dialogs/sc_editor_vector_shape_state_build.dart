part of '../sc_editor_screen.dart';

mixin _ScVectorShapeStateBuildMixin on _ScVectorShapeEditorDialogStateBase {
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context).size;
    final width = (media.width - 28).clamp(240.0, 620.0).toDouble();
    final height = (media.height - 28).clamp(300.0, 820.0).toDouble();
    final canClose = _nodes.length >= 3;
    final canSave = _closed && _nodes.length >= 3;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      backgroundColor: widget.theme.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: widget.theme.border),
      ),
      child: SizedBox(
        width: width,
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Column(
            children: [
              _buildVectorHeader(),
              const SizedBox(height: 8),
              _buildVectorCanvas(),
              const SizedBox(height: 8),
              _buildVectorPalette(),
              const SizedBox(height: 6),
              _buildVectorValidationInfo(),
              const SizedBox(height: 4),
              _buildVectorFooterButtons(canClose, canSave),
            ],
          ),
        ),
      ),
    );
  }
}
