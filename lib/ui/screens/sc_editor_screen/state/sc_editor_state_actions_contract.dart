part of '../sc_editor_screen.dart';

mixin _ScEditorCoreActionsContract on BaseEditorState<ScEditorScreen> {
  String _stageFrameCacheKey(int clip, int frame, int maxDimension);

  void _clearStageFrameCache();

  void _clearEditorHistory();

  _CachedStageFrame? _takeStageFrameCache(String key);

  bool _storeStageFrameCache(String key, ScRenderedFrame frame);

  void _setActiveDockPanel(String? panel);

  void _invalidateAddPanelSymbols();

  void _prepareAddPanelSymbols();

  bool get _canUndoEditor;

  bool get _canRedoEditor;

  void _pushEditorHistory(
    String label, {
    required FutureOr<void> Function() undo,
    required FutureOr<void> Function() redo,
    String? mergeKey,
  });

  Future<void> _undoEditor();

  Future<void> _redoEditor();

  String _localizedError(Object error);

  Future<void> _importImageFromDevice({bool replaceSelected = false});

  Future<void> _createMovieClip();

  Future<void> _createTextField();

  Future<void> _createMovieClipModifier(int type);

  Future<void> _updateSelectedTextFieldString(
    int symbolId,
    int which,
    String value,
  );

  Future<void> _updateSelectedTextFieldInfo(ScTextFieldInfo value);

  void _updateMovieClipModifierType(int symbolId, int type);

  Future<void> _editSelectedVectorShape();

  Future<void> _previewMovieClip(int index);

  Future<void> _activateClip(int index, {bool render = true});

  Future<void> _selectFrame(
    int index, {
    bool fromPlayback = false,
    int maxDimension = 2048,
  });

  void _selectLayer(int index);

  Future<void> _deleteSelectedLayer();

  Future<void> _replaceLayerFromLibrary();

  Future<void> _replaceLayerInstanceSymbol(
    int layerIndex,
    int targetSymbolId,
    ScSymbolInfo targetSymbol,
    ScSymbolInfo sourceSymbol,
  );

  void _updatePosition({double? x, double? y});

  void _updateScaleRotation({double? scaleX, double? scaleY, double? rotation});

  void _updateShear(double value);

  void _updateAlpha(double value);

  void _toggleVisibility(int layerIndex);

  void _toggleLayerVisibilityAtFrame(int layerIndex, int frameIndex);

  Future<void> _moveLayer(int layerIndex, int direction);

  Future<void> _renameLayer(int layerIndex);

  void _togglePlayback();

  void _stopPlayback();

  void _stageLog(String event, [Map<String, Object?> data = const {}]);

  Widget _buildHeader();

  Widget _buildBottomDock();

  Widget _sheetHeader(String title);

  Future<void> _renderStage({
    bool stopPlaybackOnError = false,
    int maxDimension = 2048,
    bool invalidateFrameCache = true,
  });

  void _stagePointerDown(PointerDownEvent event, double fitScale);

  void _stagePointerMove(PointerMoveEvent event, double fitScale);

  void _stagePointerEnd(PointerEvent event);

  void _captureStageDragSample(PointerEvent event, Offset delta);

  Offset _sampleRecordedDelta(List<_StageDragSample> samples, int timeUs);

  void _commitStageObjectDragRecording(
    int layerIndex,
    ScTransform initial,
    Offset sceneScale,
    List<_StageDragSample> samples,
  );

  Future<void> _prepareStageDragPreview(int layerIndex, double fitScale);

  void _clearStageDragPreview();

  void _toggleTransformRecording();

  void _commitStageObjectDrag(
    int layerIndex,
    ScTransform initial,
    Offset delta,
    Offset sceneScale,
  );

  void _commitStageObjectResize(
    int layerIndex,
    ScTransform initial,
    double scaleX,
    double scaleY,
    Offset anchor,
  );

  int _pickLayerAt(Offset globalPosition);
}
