part of '../sc_editor_screen.dart';

const double _scVectorDesignSize = 512;
const double _scVectorCanvasInset = 22.0;
const List<Color> _scVectorPalette = <Color>[
  Color(0xFF202020),
  Color(0xFFFFFFFF),
  Color(0xFFE53935),
  Color(0xFFFFB300),
  Color(0xFF43A047),
  Color(0xFF1E88E5),
  Color(0xFF8E24AA),
  Color(0xFF00ACC1),
  Color(0xFF795548),
  Color(0xFF90A4AE),
  Color(0xFFEC407A),
  Color(0xFF7CB342),
];

enum _ScVectorEditorTool { pen, node }

enum _ScVectorDragTarget { anchor, incoming, outgoing, newHandle }

class _ScVectorShapeEditorDialog extends StatefulWidget {
  final AppTheme theme;
  final ScVectorShapeData initialShape;
  final String title;
  final String nameLabel;
  final String cancelLabel;
  final String clearLabel;
  final String createLabel;
  final String penLabel;
  final String nodeLabel;
  final String closePathLabel;
  final String openPathLabel;
  final String deleteNodeLabel;
  final String makeCurveLabel;
  final String makeCornerLabel;
  final String fillLabel;
  final String hint;
  final String invalidHint;

  const _ScVectorShapeEditorDialog({
    required this.theme,
    required this.initialShape,
    required this.title,
    required this.nameLabel,
    required this.cancelLabel,
    required this.clearLabel,
    required this.createLabel,
    required this.penLabel,
    required this.nodeLabel,
    required this.closePathLabel,
    required this.openPathLabel,
    required this.deleteNodeLabel,
    required this.makeCurveLabel,
    required this.makeCornerLabel,
    required this.fillLabel,
    required this.hint,
    required this.invalidHint,
  });

  @override
  State<_ScVectorShapeEditorDialog> createState() =>
      _ScVectorShapeEditorDialogState();
}
