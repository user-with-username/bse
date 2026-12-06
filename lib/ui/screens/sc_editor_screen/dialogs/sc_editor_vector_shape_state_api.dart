part of '../sc_editor_screen.dart';

mixin _ScVectorShapeStateApiMixin on State<_ScVectorShapeEditorDialog> {
  Offset _pointFromLocal(Offset local, Size size);
  void _addNode(Offset point);
  (int, _ScVectorDragTarget)? _hitTestNode(Offset point);
  void _insertNodeOnNearestSegment(Offset point);
  bool get _canToggleSelectedNodeCurve;
  void _toggleSelectedNodeCurve();
  void _onTapUp(TapUpDetails details, Size size);
  void _onPanStart(DragStartDetails details, Size size);
  void _onPanUpdate(DragUpdateDetails details, Size size);
  void _onPanEnd(DragEndDetails details);
  void _deleteSelectedNode();
  void _toggleClosed();
  void _finish();
  Widget _vectorToolChip(_ScVectorEditorTool tool, String label, IconData icon);
  Widget _vectorToolAction(
    IconData icon,
    String tooltip,
    VoidCallback? onPressed,
  );
  Widget _buildVectorCanvas();
  Widget _buildVectorPalette();
  Widget _buildVectorValidationInfo();
  Widget _buildVectorFooterButtons(bool canClose, bool canSave);
  Widget _buildVectorHeader();
}
