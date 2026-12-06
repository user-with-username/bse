part of '../sc_editor_screen.dart';

class _CheckerPainter extends CustomPainter {
  final AppTheme theme;

  const _CheckerPainter({required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 18.0;
    final base = theme.isDark
        ? const Color(0xFF1A1A1A)
        : const Color(0xFFE8E8E8);
    final alt = theme.isDark
        ? const Color(0xFF232323)
        : const Color(0xFFDCDCDC);
    final first = Paint()..color = base;
    final second = Paint()..color = alt;
    for (var y = 0; y < (size.height / cell).ceil(); y++) {
      for (var x = 0; x < (size.width / cell).ceil(); x++) {
        canvas.drawRect(
          Rect.fromLTWH(x * cell, y * cell, cell, cell),
          (x + y).isEven ? first : second,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerPainter oldDelegate) =>
      oldDelegate.theme != theme;
}

class _InfiniteCheckerPainter extends CustomPainter {
  final AppTheme theme;
  final double scale;
  final Offset translation;

  _InfiniteCheckerPainter({required this.theme, required Matrix4 transform})
    : scale = transform.getMaxScaleOnAxis(),
      translation = Offset(transform.storage[12], transform.storage[13]);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final safeScale = scale.isFinite ? scale.clamp(0.35, 8.0).toDouble() : 1.0;
    final cell = 18.0 * safeScale;
    final base = theme.isDark
        ? const Color(0xFF1A1A1A)
        : const Color(0xFFE8E8E8);
    final alt = theme.isDark
        ? const Color(0xFF232323)
        : const Color(0xFFDCDCDC);
    final first = Paint()..color = base;
    final second = Paint()..color = alt;

    final firstColumn = (-translation.dx / cell).floor();
    final firstRow = (-translation.dy / cell).floor();
    final startX = translation.dx + firstColumn * cell;
    final startY = translation.dy + firstRow * cell;
    final columns = (size.width / cell).ceil() + 2;
    final rows = (size.height / cell).ceil() + 2;
    for (var row = 0; row < rows; row++) {
      final y = startY + row * cell;
      for (var column = 0; column < columns; column++) {
        final x = startX + column * cell;
        canvas.drawRect(
          Rect.fromLTWH(x, y, cell + 0.5, cell + 0.5),
          ((firstColumn + column + firstRow + row).isEven) ? first : second,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InfiniteCheckerPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.scale != scale ||
      oldDelegate.translation != translation;
}
