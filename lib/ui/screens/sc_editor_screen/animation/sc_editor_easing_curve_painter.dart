part of '../sc_editor_screen.dart';

class _TweenEaseCurvePainter extends CustomPainter {
  final Color curveColor;
  final Color gridColor;
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const _TweenEaseCurvePainter({
    required this.curveColor,
    required this.gridColor,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final width = size.width;
    final height = size.height;
    final grid = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 0.7;
    for (var i = 1; i < 4; i++) {
      final x = width * i / 4;
      final y = height * i / 4;
      canvas.drawLine(Offset(x, 0), Offset(x, height), grid);
      canvas.drawLine(Offset(0, y), Offset(width, y), grid);
    }

    final p0 = Offset(0, height);
    final p1 = Offset(width * x1, height * (1 - y1));
    final p2 = Offset(width * x2, height * (1 - y2));
    final p3 = Offset(width, 0);
    final handles = Paint()
      ..color = gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(p0, p1, handles);
    canvas.drawLine(p3, p2, handles);

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);
    final curve = Paint()
      ..color = curveColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, curve);

    final handle = Paint()..color = curveColor;
    canvas.drawCircle(p1, 4, handle);
    canvas.drawCircle(p2, 4, handle);
    final endpoint = Paint()
      ..color = curveColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(p0, 2.5, endpoint);
    canvas.drawCircle(p3, 2.5, endpoint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TweenEaseCurvePainter oldDelegate) =>
      curveColor != oldDelegate.curveColor ||
      gridColor != oldDelegate.gridColor ||
      x1 != oldDelegate.x1 ||
      y1 != oldDelegate.y1 ||
      x2 != oldDelegate.x2 ||
      y2 != oldDelegate.y2;
}
