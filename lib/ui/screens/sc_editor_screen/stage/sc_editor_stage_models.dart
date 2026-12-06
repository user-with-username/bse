part of '../sc_editor_screen.dart';

class _StageDragSample {
  final Duration elapsed;
  final Offset delta;

  const _StageDragSample(this.elapsed, this.delta);
}

enum _StageResizeHandle {
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
}
