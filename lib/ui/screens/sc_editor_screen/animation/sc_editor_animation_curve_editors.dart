part of '../sc_editor_screen.dart';

mixin _ScEditorAnimationCurveEditorsMixin on _ScEditorScreenStateBase {
  @override
  Widget _buildCustomEaseEditor() {
    var activeHandle = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _animationSectionLabel(tr('sc_animationCustomCurve')),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const graphHeight = 76.0;
            final graphWidth = constraints.maxWidth;
            Offset controlPoint(double x, double y) =>
                Offset(x * graphWidth, (1 - y) * graphHeight);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                final p1 = controlPoint(_animationEaseX1, _animationEaseY1);
                final p2 = controlPoint(_animationEaseX2, _animationEaseY2);
                activeHandle =
                    (details.localPosition - p1).distance <=
                        (details.localPosition - p2).distance
                    ? 1
                    : 2;
              },
              onPanUpdate: (details) {
                final x = (details.localPosition.dx / graphWidth)
                    .clamp(0.0, 1.0)
                    .toDouble();
                final y = (1 - details.localPosition.dy / graphHeight)
                    .clamp(0.0, 1.0)
                    .toDouble();
                setState(() {
                  if (activeHandle == 1) {
                    _animationEaseX1 = x;
                    _animationEaseY1 = y;
                  } else {
                    _animationEaseX2 = x;
                    _animationEaseY2 = y;
                  }
                });
              },
              child: Container(
                height: graphHeight,
                decoration: BoxDecoration(
                  color: widget.theme.bg,
                  border: Border.all(color: widget.theme.border),
                  borderRadius: BorderRadius.circular(7),
                ),
                padding: const EdgeInsets.all(4),
                child: CustomPaint(
                  painter: _TweenEaseCurvePainter(
                    curveColor: widget.theme.textPrimary,
                    gridColor: widget.theme.border,
                    x1: _animationEaseX1,
                    y1: _animationEaseY1,
                    x2: _animationEaseX2,
                    y2: _animationEaseY2,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 3),
        Text(
          tr('sc_animationCustomCurveHint'),
          style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
        ),
      ],
    );
  }

  @override
  Widget _buildMotionPathEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _animationSectionLabel(tr('sc_animationPathBend')),
            const Spacer(),
            Text(
              _animationArcAmount.round().toString(),
              style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, _) {
            const graphHeight = 54.0;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) {
                final halfTravel = math.max(1.0, graphHeight * 0.5 - 6.0);
                final amount =
                    ((graphHeight * 0.5 - details.localPosition.dy) /
                            halfTravel *
                            180.0)
                        .clamp(-180.0, 180.0)
                        .toDouble();
                setState(() => _animationArcAmount = amount);
              },
              child: Container(
                height: graphHeight,
                decoration: BoxDecoration(
                  color: widget.theme.bg,
                  border: Border.all(color: widget.theme.border),
                  borderRadius: BorderRadius.circular(7),
                ),
                padding: const EdgeInsets.all(4),
                child: CustomPaint(
                  painter: _TweenMotionPathPainter(
                    pathColor: widget.theme.textPrimary,
                    gridColor: widget.theme.border,
                    bend: _animationArcAmount,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 3),
        Text(
          tr('sc_animationPathDragHint'),
          style: TextStyle(color: widget.theme.textSecondary, fontSize: 9),
        ),
        _animationPropertyToggle(
          tr('sc_tweenOrientToPath'),
          _animationOrientToPath,
          () =>
              setState(() => _animationOrientToPath = !_animationOrientToPath),
        ),
      ],
    );
  }
}
