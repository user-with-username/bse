part of '../sc_editor_screen.dart';

class _ScTextFieldOverlayPainter extends CustomPainter {
  final List<ScRenderedTextField> textFields;
  final Map<int, ui.Path> maskPaths;
  final double originX;
  final double originY;
  final double pixelsPerSceneUnit;
  final Offset sceneTranslation;
  final double sceneScaleX;
  final double sceneScaleY;
  final Offset? sceneScaleAnchor;

  const _ScTextFieldOverlayPainter({
    required this.textFields,
    required this.maskPaths,
    required this.originX,
    required this.originY,
    required this.pixelsPerSceneUnit,
    this.sceneTranslation = Offset.zero,
    this.sceneScaleX = 1.0,
    this.sceneScaleY = 1.0,
    this.sceneScaleAnchor,
  });

  Color _rgbaColor(int value) => Color.fromARGB(
    (value >> 24) & 0xFF,
    value & 0xFF,
    (value >> 8) & 0xFF,
    (value >> 16) & 0xFF,
  );

  Color _applyColorTransform(Color source, ScRenderedTextField placement) {
    int channel(double value) => value.round().clamp(0, 255).toInt();
    final alpha = channel((source.a * 255.0) * placement.alpha);
    final red = channel(
      (source.r * 255.0) * placement.multiplyRed + placement.addRed,
    );
    final green = channel(
      (source.g * 255.0) * placement.multiplyGreen + placement.addGreen,
    );
    final blue = channel(
      (source.b * 255.0) * placement.multiplyBlue + placement.addBlue,
    );
    return Color.fromARGB(alpha, red, green, blue);
  }

  TextAlign _textAlign(int value) => switch (value) {
    0 => TextAlign.right,
    1 => TextAlign.center,
    2 => TextAlign.justify,
    _ => TextAlign.left,
  };

  double _verticalOffset(int value, Rect bounds, double textHeight) {
    switch (value) {
      case 0:
        return math.max(bounds.top, bounds.bottom - textHeight).toDouble();
      case 1:
        return bounds.top +
            math.max(0, (bounds.height - textHeight) / 2).toDouble();
      default:
        return bounds.top;
    }
  }

  TextPainter _createPainter({
    required ScTextFieldInfo field,
    required Color color,
    required double fontSize,
    Paint? foreground,
  }) {
    final style = TextStyle(
      fontFamily: ScFonts.resolveFamily(
        field.fontName,
        typographyFile: field.typographyFile,
      ),
      fontFamilyFallback: ScFonts.fallbackFamilies,
      fontSize: fontSize,
      fontWeight: field.isBold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: field.isItalic ? FontStyle.italic : FontStyle.normal,
      color: foreground == null ? color : null,
      foreground: foreground,
      height: 1.0,
    );
    final painter = TextPainter(
      text: TextSpan(text: field.text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: _textAlign(field.horizontalAlign),
      maxLines: field.isMultiline ? null : 1,
      ellipsis: field.isMultiline ? null : '…',
    );
    return painter;
  }

  void _paintPainter(
    TextPainter painter,
    ScTextFieldInfo field,
    Rect bounds,
    Canvas canvas, {
    required Color color,
    Paint? foreground,
  }) {
    final top = _verticalOffset(field.verticalAlign, bounds, painter.height);
    final bendDegrees = field.bendAngle;
    if (bendDegrees.abs() < 0.1 ||
        field.isMultiline ||
        field.text.contains('\n') ||
        field.text.contains('\r') ||
        painter.width <= 1) {
      painter.paint(canvas, Offset(bounds.left, top));
      return;
    }

    final runes = field.text.runes.toList(growable: false);
    if (runes.length <= 1) {
      painter.paint(canvas, Offset(bounds.left, top));
      return;
    }
    final angle = bendDegrees.abs() * math.pi / 180.0;
    final radius = painter.width / angle;
    if (!radius.isFinite || radius <= 0) {
      painter.paint(canvas, Offset(bounds.left, top));
      return;
    }
    final direction = bendDegrees.isNegative ? -1.0 : 1.0;
    final lineMetrics = painter.computeLineMetrics();
    final baseline = lineMetrics.isEmpty
        ? painter.height
        : lineMetrics.first.baseline;
    var codeUnitOffset = 0;
    for (final rune in runes) {
      final glyphText = String.fromCharCode(rune);
      final startX = painter
          .getOffsetForCaret(TextPosition(offset: codeUnitOffset), Rect.zero)
          .dx;
      codeUnitOffset += glyphText.length;
      final endX = painter
          .getOffsetForCaret(TextPosition(offset: codeUnitOffset), Rect.zero)
          .dx;
      final centerX = (startX + endX) / 2.0;
      final theta = ((centerX / painter.width) - 0.5) * angle;
      final x = bounds.left + painter.width / 2.0 + radius * math.sin(theta);
      final y = top + baseline + direction * radius * (1.0 - math.cos(theta));
      final glyphPainter = _createPainter(
        field: field.copyWith(text: glyphText),
        color: color,
        fontSize: field.fontSize.toDouble(),
        foreground: foreground,
      )..layout();
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(direction * theta);
      glyphPainter.paint(canvas, Offset(-glyphPainter.width / 2.0, -baseline));
      canvas.restore();
      glyphPainter.dispose();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = pixelsPerSceneUnit;
    if (!scale.isFinite || scale <= 0) return;

    canvas.save();
    canvas.translate(-originX * scale, -originY * scale);
    canvas.scale(scale);
    canvas.translate(sceneTranslation.dx, sceneTranslation.dy);
    final scaleAnchor = sceneScaleAnchor;
    if (scaleAnchor != null &&
        sceneScaleX.isFinite &&
        sceneScaleY.isFinite &&
        sceneScaleX > 0 &&
        sceneScaleY > 0) {
      canvas.translate(scaleAnchor.dx, scaleAnchor.dy);
      canvas.scale(sceneScaleX, sceneScaleY);
      canvas.translate(-scaleAnchor.dx, -scaleAnchor.dy);
    }

    for (final placement in textFields) {
      final field = placement.field;
      final bounds = field.bounds;
      if (field.text.isEmpty || bounds.width <= 0 || bounds.height <= 0)
        continue;
      final matrix = placement.transform;
      canvas.save();
      final maskPath = maskPaths[placement.maskIndex];
      if (maskPath != null) canvas.clipPath(maskPath);
      canvas.transform(
        Float64List.fromList(<double>[
          matrix.a,
          matrix.b,
          0,
          0,
          matrix.c,
          matrix.d,
          0,
          0,
          0,
          0,
          1,
          0,
          matrix.x,
          matrix.y,
          0,
          1,
        ]),
      );
      canvas.clipRect(bounds);

      final fontSize = math.max(1.0, field.fontSize.toDouble()).toDouble();
      final textColor = _applyColorTransform(
        _rgbaColor(field.fontColor),
        placement,
      );
      final outlineColor = _applyColorTransform(
        _rgbaColor(field.outlineColor),
        placement,
      );
      final maxWidth = math.max(1.0, bounds.width).toDouble();

      if (outlineColor.a > 0) {
        final outlinePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = math.max(0.6, fontSize * 0.07).toDouble()
          ..color = outlineColor;
        final outlinePainter = _createPainter(
          field: field,
          color: outlineColor,
          fontSize: fontSize,
          foreground: outlinePaint,
        )..layout(maxWidth: maxWidth);
        _paintPainter(
          outlinePainter,
          field,
          bounds,
          canvas,
          color: outlineColor,
          foreground: outlinePaint,
        );
        outlinePainter.dispose();
      }

      final textPainter = _createPainter(
        field: field,
        color: textColor,
        fontSize: fontSize,
      )..layout(maxWidth: maxWidth);
      _paintPainter(textPainter, field, bounds, canvas, color: textColor);
      textPainter.dispose();
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScTextFieldOverlayPainter oldDelegate) =>
      !identical(textFields, oldDelegate.textFields) ||
      originX != oldDelegate.originX ||
      originY != oldDelegate.originY ||
      pixelsPerSceneUnit != oldDelegate.pixelsPerSceneUnit ||
      sceneTranslation != oldDelegate.sceneTranslation ||
      sceneScaleX != oldDelegate.sceneScaleX ||
      sceneScaleY != oldDelegate.sceneScaleY ||
      sceneScaleAnchor != oldDelegate.sceneScaleAnchor ||
      !identical(maskPaths, oldDelegate.maskPaths);
}
