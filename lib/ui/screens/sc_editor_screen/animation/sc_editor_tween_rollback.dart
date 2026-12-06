part of '../sc_editor_screen.dart';

mixin _ScEditorTweenRollbackMixin on _ScEditorScreenStateBase {
  @override
  void _rollbackFailedTween(
    ScFlashDocument document,
    int clipIndex,
    int startFrame,
    int insertedFrames,
    int layerIndex,
    Map<int, _AnimationFrameSnapshot> snapshots,
  ) {
    for (var i = 0; i < insertedFrames; i++) {
      try {
        document.deleteFrame(clipIndex, startFrame + 1);
      } catch (_) {
        break;
      }
    }
    for (final entry in snapshots.entries) {
      final frame = entry.key;
      final snapshot = entry.value;
      try {
        final visibleNow = document.isLayerVisible(
          clipIndex,
          frame,
          layerIndex,
        );
        if (snapshot.visible) {
          if (!visibleNow)
            document.setLayerVisible(clipIndex, frame, layerIndex, true);
          final oldTransform = snapshot.transform;
          if (oldTransform != null)
            document.setLayerTransform(
              clipIndex,
              frame,
              layerIndex,
              oldTransform,
            );
          document.setLayerAlpha(clipIndex, frame, layerIndex, snapshot.alpha);
        } else if (visibleNow) {
          document.setLayerVisible(clipIndex, frame, layerIndex, false);
        }
      } catch (_) {}
    }
  }
}
