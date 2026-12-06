part of '../sc_editor_screen.dart';

class _ScVectorShapePainter extends CustomPainter {
  final List<ScVectorNode> nodes;
  final Color color;
  final bool closed;
  final int? selectedNode;

  const _ScVectorShapePainter({
    required this.nodes,
    required this.color,
    required this.closed,
    required this.selectedNode,
  });

  Path _createPath() {
    final path = Path();
    if (nodes.isEmpty) return path;
    path.moveTo(nodes.first.anchor.dx, nodes.first.anchor.dy);
    final segmentCount = closed ? nodes.length : nodes.length - 1;
    for (var i = 0; i < segmentCount; i++) {
      final current = nodes[i];
      final next = nodes[(i + 1) % nodes.length];
      final c1 = current.outgoing ?? current.anchor;
      final c2 = next.incoming ?? next.anchor;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, next.anchor.dx, next.anchor.dy);
    }
    if (closed) path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    const inset = 22.0;
    canvas.translate(inset, inset);
    canvas.scale(
      (size.width - inset * 2) / 512,
      (size.height - inset * 2) / 512,
    );
    final background = Paint()
      ..color = const Color(0xFF8A8A8A).withValues(alpha: 0.08);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 512, 512), background);
    final grid = Paint()
      ..color = const Color(0xFF888888).withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 32; i < 512; i += 32) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i.toDouble(), 512), grid);
      canvas.drawLine(Offset(0, i.toDouble()), Offset(512, i.toDouble()), grid);
    }

    if (nodes.isNotEmpty) {
      final path = _createPath();
      if (closed) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.75)
            ..style = PaintingStyle.fill,
        );
      }
      final outlinePaint = Paint()
        ..color = color.computeLuminance() < 0.3 ? Colors.white : Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..isAntiAlias = true;
      canvas.drawPath(path, outlinePaint);
    }

    for (var i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      if (node.incoming != null) {
        canvas.drawLine(
          node.anchor,
          node.incoming!,
          grid..color = Colors.lightBlueAccent.withValues(alpha: 0.9),
        );
        canvas.drawCircle(
          node.incoming!,
          5,
          Paint()..color = Colors.lightBlueAccent,
        );
      }
      if (node.outgoing != null) {
        canvas.drawLine(
          node.anchor,
          node.outgoing!,
          grid..color = Colors.lightBlueAccent.withValues(alpha: 0.9),
        );
        canvas.drawCircle(
          node.outgoing!,
          5,
          Paint()..color = Colors.lightBlueAccent,
        );
      }
      canvas.drawCircle(
        node.anchor,
        i == selectedNode ? 8 : 6,
        Paint()..color = i == selectedNode ? Colors.orangeAccent : Colors.white,
      );
      canvas.drawCircle(
        node.anchor,
        i == selectedNode ? 8 : 6,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScVectorShapePainter oldDelegate) => true;
}
