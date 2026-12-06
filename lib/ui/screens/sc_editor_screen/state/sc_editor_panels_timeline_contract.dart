part of '../sc_editor_screen.dart';

mixin _ScEditorPanelsTimelineContract on BaseEditorState<ScEditorScreen> {
  Future<void> _showObjectActionSheet(int layerIndex);

  ui.Rect? _selectedBoundsInImage();

  Widget _buildStage();

  _ScFrameLayerSnapshot _captureLayerSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
    int layer,
  );

  void _applyLayerSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
    int layer,
    _ScFrameLayerSnapshot snapshot,
  );

  _ScFrameSnapshot _captureFrameSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
  );

  void _applyFrameSnapshot(
    ScFlashDocument document,
    int clip,
    int frame,
    _ScFrameSnapshot snapshot,
  );

  int _insertFrameSnapshot(
    ScFlashDocument document,
    int clip,
    int index,
    _ScFrameSnapshot snapshot,
  );

  void _beginTimelineFrameRangeSelection(int frame);

  void _extendTimelineFrameRangeSelection(int extent);

  void _selectTimelineFrameRange(int frame);

  void _toggleTimelineFrameSelection(int frame);

  void _clearTimelineFrameSelection();

  void _copySelectedTimelineFrames();

  void _cutSelectedTimelineFrames();

  void _insertFrameSnapshots(
    ScFlashDocument document,
    int clip,
    int insertAt,
    List<_ScFrameSnapshot> snapshots,
  );

  void _deleteFrameIndices(
    ScFlashDocument document,
    int clip,
    List<int> indices,
  );

  int? _shiftMarkerForInsert(int? marker, int insertAt, int count);

  void _duplicateSelectedTimelineFrames();

  void _deleteSelectedTimelineFrames();

  void _pasteCopiedTimelineFrames();

  Future<void> _showTimelineSelectionActions();

  void _ensureTimelineScrollControllers(int layerCount);

  ScrollController _timelineControllerForLayer(int layerIndex);

  void _syncTimelineScroll(ScrollController source);

  Future<void> _ensureLayersLoaded({Offset? pendingPick});

  Future<void> _refreshLayers({bool keepSelection = true});

  void _refreshAfterTimelineEdit({required int frame});

  void _addFrame();

  void _duplicateFrame();

  void _deleteFrame();

  void _saveFrameLabel(String value);

  void _saveFps(String value);

  Future<void> _showTweenSheet();

  void _ensureLayerVisibleAtFrame(int layerIndex, int frameIndex);

  Future<void> _addAnimationPose();

  Future<void> _showTimelineSheet();

  Widget _buildTimelinePanel({
    required TextEditingController frameLabelController,
  });

  Future<void> _showClipPickerSheet();

  void _toggleDockNavigationPanel(String panel);

  Future<void> _showPropertiesSheet();

  Widget _buildNavigationPanel();

  Widget _buildAddLayerPanelContent();

  Future<void> _addSymbolToStage(ScSymbolInfo symbol);

  Widget _buildPropertiesContent();

  Widget _numberField(
    String label,
    double value,
    ValueChanged<double> onSubmit,
  );

  Widget _compactCreateButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool enabled = true,
  });

  Future<void> _showAddLayerSheet();

  Widget _buildSymbolLibrary();

  Color get _animationAccent;

  Future<void> _showAnimationStudio();

  Widget _buildAnimationStudioPanel();

  Future<void> _showFrameActions(int frame);
}
