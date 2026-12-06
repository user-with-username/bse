part of '../sc_editor_screen.dart';

class _CheckerPatchPainter extends CustomPainter {
  final Rect bounds;
  final AppTheme theme;

  const _CheckerPatchPainter({required this.bounds, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    if (bounds.isEmpty) return;
    const cell = 18.0;
    final base = theme.isDark
        ? const Color(0xFF1A1A1A)
        : const Color(0xFFE8E8E8);
    final alt = theme.isDark
        ? const Color(0xFF232323)
        : const Color(0xFFDCDCDC);
    final first = Paint()..color = base;
    final second = Paint()..color = alt;
    canvas.save();
    canvas.clipRect(bounds);
    final startX = (bounds.left / cell).floor();
    final endX = (bounds.right / cell).ceil();
    final startY = (bounds.top / cell).floor();
    final endY = (bounds.bottom / cell).ceil();
    for (var y = startY; y < endY; y++) {
      for (var x = startX; x < endX; x++) {
        canvas.drawRect(
          Rect.fromLTWH(x * cell, y * cell, cell, cell),
          (x + y).isEven ? first : second,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CheckerPatchPainter oldDelegate) =>
      oldDelegate.bounds != bounds || oldDelegate.theme != theme;
}
