import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

class CsvAutoScrollController {
  static const double _edgeZone = 60.0;
  static const double _maxSpeed = 16.0;

  Timer? _timer;
  Offset? _lastGlobalPosition;
  double _acceleration = 1.0;

  bool get isRunning => _timer != null && _timer!.isActive;

  void updateLastPosition(Offset globalPosition) {
    _lastGlobalPosition = globalPosition;
  }

  void start({
    required Offset globalPosition,
    required GlobalKey viewportKey,
    required TransformationController transformationController,
    required List<double> columnPositions,
    required List<double> columnWidths,
    required List<double> rowPositions,
    required List<double> rowHeights,
    required bool Function() shouldContinue,
    required void Function(Offset globalPosition) onTick,
  }) {
    updateLastPosition(globalPosition);
    if (isRunning) return;

    _timer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!shouldContinue() || _lastGlobalPosition == null) {
        timer.cancel();
        _acceleration = 1.0;
        return;
      }

      final RenderBox? renderBox =
          viewportKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox == null) return;

      final Offset localPos = renderBox.globalToLocal(_lastGlobalPosition!);
      final double width = renderBox.size.width;
      final double height = renderBox.size.height;

      final (double targetDx, double targetDy, bool isBeyondEdge) =
          _computeEdgeVelocity(localPos, width, height);

      if (isBeyondEdge) {
        _acceleration = math.min(3.0, _acceleration + 0.05);
        _applyScrollStep(
          transformationController: transformationController,
          stepX: targetDx * _acceleration,
          stepY: targetDy * _acceleration,
          viewportWidth: width,
          viewportHeight: height,
          columnPositions: columnPositions,
          columnWidths: columnWidths,
          rowPositions: rowPositions,
          rowHeights: rowHeights,
        );
      } else {
        _acceleration = 1.0;
      }

      onTick(_lastGlobalPosition!);
    });
  }

  (double, double, bool) _computeEdgeVelocity(
    Offset localPos,
    double width,
    double height,
  ) {
    double targetDx = 0.0;
    double targetDy = 0.0;
    bool isBeyondEdge = false;

    if (localPos.dy < _edgeZone) {
      targetDy = _maxSpeed * (1.0 - (localPos.dy / _edgeZone));
      isBeyondEdge = true;
    } else if (localPos.dy > height - _edgeZone) {
      final double bottomDepth =
          (localPos.dy - (height - _edgeZone)) / _edgeZone;
      targetDy = -_maxSpeed * bottomDepth.clamp(0.0, 1.0);
      isBeyondEdge = true;
    }

    if (localPos.dx < _edgeZone) {
      targetDx = _maxSpeed * (1.0 - (localPos.dx / _edgeZone));
      isBeyondEdge = true;
    } else if (localPos.dx > width - _edgeZone) {
      final double rightDepth = (localPos.dx - (width - _edgeZone)) / _edgeZone;
      targetDx = -_maxSpeed * rightDepth.clamp(0.0, 1.0);
      isBeyondEdge = true;
    }

    return (targetDx, targetDy, isBeyondEdge);
  }

  void _applyScrollStep({
    required TransformationController transformationController,
    required double stepX,
    required double stepY,
    required double viewportWidth,
    required double viewportHeight,
    required List<double> columnPositions,
    required List<double> columnWidths,
    required List<double> rowPositions,
    required List<double> rowHeights,
  }) {
    final Matrix4 matrix = transformationController.value;
    final double currentX = matrix.storage[12];
    final double currentY = matrix.storage[13];
    final double scale = matrix.getMaxScaleOnAxis();

    final double totalWidth =
        (columnPositions.isNotEmpty
            ? columnPositions.last + columnWidths.last
            : viewportWidth) *
        scale;
    final double totalHeight =
        (rowPositions.isNotEmpty
            ? rowPositions.last + rowHeights.last
            : viewportHeight) *
        scale;

    final double minX = viewportWidth - totalWidth;
    final double minY = viewportHeight - totalHeight;

    final double newX = totalWidth < viewportWidth
        ? 0.0
        : (currentX + stepX).clamp(minX, 0.0);
    final double newY = totalHeight < viewportHeight
        ? 0.0
        : (currentY + stepY).clamp(minY, 0.0);

    transformationController.value = Matrix4.identity()
      ..scaleByDouble(scale, scale, 1.0, 1.0)
      ..translateByDouble(newX / scale, newY / scale, 0.0, 1.0);
  }

  void stop() {
    _timer?.cancel();
    _lastGlobalPosition = null;
    _acceleration = 1.0;
  }

  void dispose() => _timer?.cancel();
}
