part of '../sc_editor_screen.dart';

class _EditorHistoryEntry {
  final String label;
  final String? mergeKey;
  final FutureOr<void> Function() undo;
  FutureOr<void> Function() redo;
  final VoidCallback? dispose;
  final int beforeStateToken;
  int afterStateToken;

  _EditorHistoryEntry({
    required this.label,
    required this.undo,
    required this.redo,
    required this.beforeStateToken,
    required this.afterStateToken,
    this.mergeKey,
    this.dispose,
  });
}

class _ScFrameLayerSnapshot {
  final bool visible;
  final ScTransform? transform;
  final double alpha;

  const _ScFrameLayerSnapshot({
    required this.visible,
    required this.transform,
    required this.alpha,
  });
}

class _ScFrameSnapshot {
  final String label;
  final List<_ScFrameLayerSnapshot> layers;

  const _ScFrameSnapshot({required this.label, required this.layers});
}

class _CachedStageFrame {
  final ui.Image? image;
  final File? imageFile;
  final bool hasImage;
  final double pixelsPerSceneUnit;
  final double originX;
  final double originY;
  final ScRenderDiagnostics diagnostics;
  final List<ScRenderedTextField> textFields;
  final Map<int, ui.Path> maskPaths;
  final int byteSize;

  const _CachedStageFrame({
    required this.image,
    this.imageFile,
    required this.hasImage,
    required this.pixelsPerSceneUnit,
    required this.originX,
    required this.originY,
    required this.diagnostics,
    required this.textFields,
    required this.maskPaths,
    required this.byteSize,
  });

  factory _CachedStageFrame.fromRendered(ScRenderedFrame frame) {
    final image = frame.image;
    return _CachedStageFrame(
      image: image,
      imageFile: null,
      hasImage: image != null,
      pixelsPerSceneUnit: frame.pixelsPerSceneUnit,
      originX: frame.originX,
      originY: frame.originY,
      diagnostics: frame.diagnostics,
      textFields: frame.textFields,
      maskPaths: frame.maskPaths,
      byteSize:
          (image == null ? 0 : image.width * image.height * 4) +
          frame.textFields.length * 192 +
          frame.maskPaths.length * 256,
    );
  }
}

class ScEditorScreen extends BaseEditor {
  const ScEditorScreen({
    super.key,
    required super.fileName,
    required super.filePath,
    required this.projectDirectoryUri,
    required this.fullPath,
    required super.theme,
    required super.language,
  });

  final String projectDirectoryUri;
  final String fullPath;

  @override
  State<ScEditorScreen> createState() => _ScEditorScreenState();
}
