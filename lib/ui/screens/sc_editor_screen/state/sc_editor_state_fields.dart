part of '../sc_editor_screen.dart';

mixin _ScEditorStateFieldsMixin on BaseEditorState<ScEditorScreen> {
  ScFlashDocument? _document;
  ui.Image? _stageImage;

  int _stageImageClipIndex = -1;
  List<ScRenderedTextField> _stageTextFields = const <ScRenderedTextField>[];
  Map<int, ui.Path> _stageMaskPaths = const <int, ui.Path>{};

  final LinkedHashMap<String, _CachedStageFrame> _stageFrameCache =
      LinkedHashMap<String, _CachedStageFrame>();
  int _stageFrameCacheBytes = 0;
  int _stageFrameCacheEpoch = 0;

  final Map<String, _CachedStageFrame> _preRenderedStageFrames =
      <String, _CachedStageFrame>{};
  Directory? _stageFrameCacheDirectory;
  int _preRenderedDiskBytes = 0;
  int _clipPreloadTicket = 0;
  int _clipPreloadFrame = 0;
  int _clipPreloadFrameCount = 0;
  bool _clipPreloading = false;

  bool _backgroundClipCacheDisabledForSession = false;

  int get _stageFrameCacheLimitBytes => 128 * 1024 * 1024;
  int get _stageFrameCacheLimitEntries => 240;
  int get _trackCount => 8;
  List<ScLayerInfo> _layers = const [];
  int _clipIndex = 0;
  int _frameIndex = 0;

  final ValueNotifier<int> _playbackFrameIndexNotifier = ValueNotifier<int>(0);
  int _frameCount = 0;
  int _fps = 24;
  int? _selectedLayer;
  ScTransform? _transform;
  double _alpha = 100.0;
  String? _stageError;
  ScRenderDiagnostics _stageDiagnostics = const ScRenderDiagnostics();
  double _stageOriginX = 0.0;
  double _stageOriginY = 0.0;
  final GlobalKey _stageImageKey = GlobalKey();
  double _stageViewportAspect = 0.0;
  ScFlashDocument? _stageViewportAspectDocument;
  double? _pendingStageViewportAspect;
  ScFlashDocument? _pendingStageViewportAspectDocument;
  bool _stageViewportAspectUpdateScheduled = false;
  bool _stageViewportAspectUpdateRunning = false;
  bool _stageViewportAspectChangePending = false;
  Offset? _stagePointerStartLocal;
  Offset? _stageDragScale;
  int? _stageDragTargetLayer;
  ScTransform? _stageDragInitialTransform;
  ui.Image? _stageDragPreviewImage;
  ui.Image? _stageDragUnderlayImage;
  List<ScRenderedTextField>? _stageDragPreviewTextFields;
  List<ScRenderedTextField>? _stageDragUnderlayTextFields;
  Map<int, ui.Path> _stageDragPreviewMaskPaths = const <int, ui.Path>{};
  Map<int, ui.Path> _stageDragUnderlayMaskPaths = const <int, ui.Path>{};
  Rect? _stageDragPreviewRect;
  bool _stageDragPreviewPending = false;
  bool _stageDragFinishPending = false;
  int _stageDragPreparationTicket = 0;
  Future<void>? _stageDragPreparationFuture;
  final ValueNotifier<Offset> _stageDragDeltaNotifier = ValueNotifier<Offset>(
    Offset.zero,
  );
  final ValueNotifier<Rect?> _stageResizePreviewRectNotifier =
      ValueNotifier<Rect?>(null);
  _StageResizeHandle? _stageResizeHandle;
  Rect? _stageResizeInitialBoundsInImage;
  Rect? _stageResizePreviewBoundsInImage;
  Offset? _stageResizeAnchorInScene;

  final ValueNotifier<Offset> _stageVisualOffsetNotifier =
      ValueNotifier<Offset>(Offset.zero);
  Offset? _stageCommittedDragDelta;

  ui.Rect? _stageLastSelectionBoundsInImage;
  ScFlashDocument? _stageLastSelectionDocument;
  int _stageLastSelectionClipIndex = -1;
  int _stageLastSelectionFrameIndex = -1;
  int _stageLastSelectionLayerIndex = -1;
  int _stageLastSelectionImageRevision = -1;

  int _stageImageRevision = 0;
  int _stageRenderImageRevisionAtStart = 0;
  double _stageLastFitScale = 1.0;
  double _stageLastFitScaleY = 1.0;
  bool _rendering = false;
  bool _playing = false;

  bool _stageInteractionActive = false;
  bool _recordTransforms = false;
  bool _justRecordedAnimation = false;
  int? _animationStartFrame;
  int? _animationEndFrame;
  bool _animationStudioOpen = false;
  String? _activeDockPanel;
  int _timelinePanelTab = 0;

  final Set<int> _selectedLayerIndices = <int>{};
  bool _layerMultiSelectMode = false;
  final ValueNotifier<String?> _dockPanelNotifier = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<bool> _renderBusyNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int> _stageRevisionNotifier = ValueNotifier<int>(0);
  final ValueNotifier<List<ScSymbolInfo>?> _addPanelSymbolsNotifier =
      ValueNotifier<List<ScSymbolInfo>?>(null);
  TextEditingController? _dockFrameLabelController;
  int _addPanelSymbolsBuildTicket = 0;
  bool _clipLoading = false;
  bool _shapeProcessing = false;
  String? _shapeProcessingMessage;
  int _clipActivationTicket = 0;
  int _layersLoadedClipIndex = -1;
  bool _layersLoading = false;
  Future<void>? _layersLoadFuture;
  Offset? _pendingLayerPick;

  bool _playbackFramesPrepared = false;
  bool _pendingPreviewPlayback = false;
  bool _renderJobActive = false;
  bool _renderQueued = false;
  int? _queuedRenderMaxDimension;
  bool _queuedRenderStopPlaybackOnError = false;
  bool _queuedRenderInvalidateFrameCache = false;
  int _layersRefreshTicket = 0;
  int _animationTab = 0;
  String _animationTweenKind = 'motion';
  String _animationEase = 'classic';
  double _animationEaseX1 = 0.25;
  double _animationEaseY1 = 0.10;
  double _animationEaseX2 = 0.25;
  double _animationEaseY2 = 1.00;
  String _animationRotationMode = 'auto';
  bool _animationIncludeX = true;
  bool _animationIncludeY = true;
  bool _animationIncludeRotation = true;
  bool _animationIncludeScaleX = true;
  bool _animationIncludeScaleY = true;
  bool _animationIncludeShear = true;
  bool _animationIncludeAlpha = false;
  bool _animationOrientToPath = false;
  bool _animationAdvancedOpen = false;
  double _animationArcAmount = 0.0;
  bool _stageDragRecordEnabled = false;
  Duration? _stageDragRecordStart;
  final List<_StageDragSample> _stageDragRecordSamples = <_StageDragSample>[];
  bool _saving = false;
  String _savePhase = 'document';
  bool _externalTextureArtifactsDirty = false;
  int _renderTicket = 0;
  double _stageRenderScale = 1.0;
  final TransformationController _stageTransformController =
      TransformationController();

  int _stageQualityDimension = 2048;
  int _stageImageQualityDimension = 2048;
  int _stageImageFrameIndex = -1;
  Timer? _stageQualityRenderTimer;
  ScrollController? _timelineRulerScrollController;
  final Map<int, ScrollController> _timelineLayerScrollControllers =
      <int, ScrollController>{};
  bool _syncingTimelineScroll = false;
  double _timelineScrollOffset = 0.0;
  final Set<int> _stagePointers = <int>{};
  Offset? _lastStagePointer;
  bool _stageDragChanged = false;
  bool _stageSelectionOnlyGesture = false;
  Timer? _playTimer;
  Timer? _stageLongPressTimer;
  int? _stageLongPressLayer;
  bool _stageLongPressTriggered = false;
  final List<_EditorHistoryEntry> _undoHistory = <_EditorHistoryEntry>[];
  final List<_EditorHistoryEntry> _redoHistory = <_EditorHistoryEntry>[];
  bool _historyBusy = false;
  bool _applyingHistory = false;
  int _historyRevision = 0;
  int _historyStateToken = 0;
  int _savedHistoryStateToken = 0;
  int _nextHistoryStateToken = 1;
  bool _historyMergeBarrier = true;
  DateTime? _lastSystemBackAt;
  bool _allowEditorPop = false;
  bool _closeRequestActive = false;
  final Set<int> _selectedTimelineFrames = <int>{};
  bool _frameSelectionMode = false;
  int? _frameSelectionAnchor;
  List<_ScFrameSnapshot> _frameClipboard = <_ScFrameSnapshot>[];
}
