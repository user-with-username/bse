part of '../sc_editor_screen.dart';

class _TweenMotionPathPainter extends CustomPainter {
  final Color pathColor;
  final Color gridColor;
  final double bend;

  const _TweenMotionPathPainter({
    required this.pathColor,
    required this.gridColor,
    required this.bend,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final width = size.width;
    final height = size.height;
    final baseline = height * 0.5;
    final grid = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 0.7;
    canvas.drawLine(Offset(8, baseline), Offset(width - 8, baseline), grid);
    final p0 = Offset(8, baseline);
    final p2 = Offset(width - 8, baseline);
    final p1 = Offset(width * 0.5, baseline + bend / 180 * (height * 0.42));
    final guide = Paint()
      ..color = gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(p0, p1, guide);
    canvas.drawLine(p1, p2, guide);
    final curve = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);
    canvas.drawPath(
      curve,
      Paint()
        ..color = pathColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(p1, 4, Paint()..color = pathColor);
    final endpoint = Paint()
      ..color = pathColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(p0, 2.5, endpoint);
    canvas.drawCircle(p2, 2.5, endpoint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TweenMotionPathPainter oldDelegate) =>
      pathColor != oldDelegate.pathColor ||
      gridColor != oldDelegate.gridColor ||
      bend != oldDelegate.bend;
}
