part of '../sc_editor_screen.dart';

class _ScSelectionOutlinePainter extends CustomPainter {
  final ui.Rect bounds;
  final Color color;

  const _ScSelectionOutlinePainter({required this.bounds, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (bounds.isEmpty) return;
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final halo = Paint()
      ..color = const Color(0xFF202020).withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4;
    final rect = bounds.inflate(1.5);
    canvas.drawRect(rect, halo);
    canvas.drawRect(rect, outline);
    final handle = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (final point in <Offset>[
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      canvas.drawCircle(point, 3.0, handle);
    }
  }

  @override
  bool shouldRepaint(covariant _ScSelectionOutlinePainter oldDelegate) =>
      oldDelegate.bounds != bounds || oldDelegate.color != color;
}
