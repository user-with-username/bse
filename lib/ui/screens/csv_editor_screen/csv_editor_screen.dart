import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:bse/core/constants/strings.dart';
import 'package:bse/core/data/csv_row_parser.dart';
import 'package:bse/core/editor/base_editor.dart';
import 'package:bse/core/models/cell_position.dart';
import 'package:bse/core/models/csv_delta.dart';
import 'package:bse/core/models/search_result.dart';
import 'package:bse/core/storage/content_json_manager.dart';
import 'package:bse/ui/state/csv_autoscroll_controller.dart';
import 'package:bse/ui/state/csv_cell_editor_controller.dart';
import 'package:bse/ui/state/csv_collapse_controller.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_search_controller.dart';
import 'package:bse/ui/state/csv_selection_controller.dart';
import 'package:bse/ui/state/position_index.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_column_settings_sheet.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_table.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_top_bar.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_row_diff_sheet.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

class CsvEditorScreen extends BaseEditor {
  final String projectDir;
  final String fullPath;

  const CsvEditorScreen({
    super.key,
    required super.fileName,
    required super.filePath,
    required super.theme,
    required super.language,
    required this.projectDir,
    required this.fullPath,
  });

  @override
  State<CsvEditorScreen> createState() => _CsvEditorScreenState();
}

class _CsvEditorScreenState extends BaseEditorState<CsvEditorScreen> {
  final GlobalKey _tableKey = GlobalKey();

  List<List<String>> _rawCsvData = [];
  List<List<String>> _originalCsvData = [];
  CsvDelta _existingDelta = CsvDelta();
  
  final Map<int, String> _rowNameMap = {};
  final Map<int, String> _colNameMap = {};

  late ContentJsonManager _contentManager;

  final CsvColumnController _columns = CsvColumnController();
  final CsvCollapseController _collapse = CsvCollapseController();
  final CsvLayoutController _layout = CsvLayoutController();
  final CsvSelectionController _selection = CsvSelectionController();
  final CsvCellEditorController _cellEditor = CsvCellEditorController();
  final CsvSearchController _search = CsvSearchController();
  final CsvAutoScrollController _autoScroll = CsvAutoScrollController();

  final TransformationController _transformationController =
      TransformationController();
  final Map<String, TextPainter> _textPainterCache = {};

  final TextEditingController _searchTextFieldController =
      TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFieldVisible = false;

  bool _isScrolling = false;
  Timer? _scrollTimer;
  bool _isHeaderVisible = true;

  bool _isLongPress = false;
  bool _wasDragged = false;

  static const double _approxCharWidth = 7.8;

  @override
  void initState() {
    super.initState();
    _contentManager = ContentJsonManager(widget.projectDir);
    _search.addListener(_onSearchChanged);
    _cellEditor.focusNode.addListener(() {
      if (!_cellEditor.focusNode.hasFocus) {
        _commitCellEdit();
      }
    });
  }

  @override
  void dispose() {
    _autoScroll.dispose();
    _transformationController.dispose();
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    _searchTextFieldController.dispose();
    _searchFocusNode.dispose();
    _cellEditor.dispose();
    _textPainterCache.clear();
    _scrollTimer?.cancel();
    super.dispose();
  }

  @override
  Future<void> open() async {
    try {
      final file = File(widget.filePath);
      if (!await file.exists()) {
        throw 'Файл не найден: ${widget.filePath}';
      }

      final rawContent = await file.readAsString();
      
      try {
        final rawResult = await compute(CsvRowParser.parse, rawContent);
        final List<List<String>> parsed = (rawResult as List)
            .map((row) => (row as List).map((cell) => cell.toString()).toList())
            .toList();
        
        if (parsed.isNotEmpty && parsed[0].isNotEmpty) {
          _rawCsvData = parsed;
          _originalCsvData = parsed.map((row) => List<String>.from(row)).toList();
          
          _buildMappingFromCsv();
        }
      } catch (e) {
        throw Exception('Failed to parse CSV file: $e');
      }

      await _loadAndApplyDelta();

      _collapse.recomputeParents(_rawCsvData);
      _updateVisibleData();

      if (mounted) {
        setState(() => isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      }
    }
  }

  void _buildMappingFromCsv() {
    if (_rawCsvData.isEmpty) return;
    
    _rowNameMap.clear();
    _colNameMap.clear();
    
    final headers = _rawCsvData[0];
    for (int i = 0; i < headers.length; i++) {
      if (headers[i].isNotEmpty) {
        _colNameMap[i] = headers[i];
      }
    }
    
    for (int i = 1; i < _rawCsvData.length; i++) {
      final row = _rawCsvData[i];
      if (row.isNotEmpty && row[0].isNotEmpty) {
        _rowNameMap[i - 1] = row[0];
      }
    }
  }

  Future<void> _loadAndApplyDelta() async {
    final tableName = p.basenameWithoutExtension(widget.fullPath);
    _existingDelta = await _contentManager.loadDelta(tableName);

    final headers = _rawCsvData.isNotEmpty 
        ? List<String>.from(_rawCsvData.first) 
        : [];
    _existingDelta.applyToData(_rawCsvData, headers.map((h) => h.toString()).toList(), _rowNameMap);
    
    _originalCsvData = _rawCsvData.map((row) => List<String>.from(row)).toList();
  }

  @override
  void edit(EditIntent intent) {
    final target = intent.target;
    if (target is! CellPosition) return;

    final int rawRow = _layout.visibleToRawIndexMap[target.visibleRowIndex];
    final String value = (intent.value as String?) ?? '';

    while (_rawCsvData[rawRow].length <= target.rawColumnIndex) {
      _rawCsvData[rawRow].add('');
    }
    _rawCsvData[rawRow][target.rawColumnIndex] = value;
    
    _updateVisibleData();
  }

  @override
  Future<void> save() async {
    if (_cellEditor.isEditing) {
      _commitCellEdit();
    }

    if (_rawCsvData.isEmpty) {
      showEditorSnackBar(_getString('csv_noData', 'No data'));
      return;
    }

    await _saveCsv();
    await _updateDeltaInContentJson();

    _originalCsvData = _rawCsvData.map((row) => List<String>.from(row)).toList();
    showEditorSnackBar(_getString('csv_deltaSaved', 'Saved'));
  }

  Future<void> _saveCsv() async {
    final StringBuffer sb = StringBuffer();
    for (var row in _rawCsvData) {
      sb.writeln(row.join(','));
    }
    final csvFile = File(widget.filePath);
    await csvFile.writeAsString(sb.toString());
  }

  Future<void> _updateDeltaInContentJson() async {
    final tableName = p.basenameWithoutExtension(widget.fullPath);
    final headers = _rawCsvData.isNotEmpty 
        ? List<String>.from(_rawCsvData.first) 
        : [];
        
    _existingDelta = await _contentManager.computeAndSaveDelta(
      tableName,
      _rawCsvData,
      _originalCsvData,
      headers.map((h) => h.toString()).toList(),
      _rowNameMap,
    );
  }

  String _getString(String key, String defaultValue) {
    try {
      final result = AppStrings.get(key, widget.language);
      return result;
    } catch (e) {
      return defaultValue;
    }
  }

  void _updateVisibleData() {
    if (_rawCsvData.isEmpty) return;

    _layout.recompute(
      rawData: _rawCsvData,
      columns: _columns,
      collapse: _collapse,
    );
    _textPainterCache.clear();

    setState(() {});

    if (_searchTextFieldController.text.isNotEmpty) {
      _search.performSearch(
        _searchTextFieldController.text,
        _layout.visibleData,
        _columns.activeColumnOrder,
      );
    }
  }

  void _onSearchChanged() {
    setState(() {});
    if (_search.hasResults && _search.currentIndex != -1) {
      _scrollToSearchResult(_search.results[_search.currentIndex]);
    }
  }

  void _scrollToSearchResult(SearchResult result) {
    final displayColIndex = _columns.activeColumnOrder.indexOf(
      result.columnIndex,
    );
    if (displayColIndex == -1) return;

    if (_layout.rowPositions.isEmpty ||
        _layout.columnPositions.isEmpty ||
        result.visibleRowIndex >= _layout.rowPositions.length ||
        displayColIndex >= _layout.columnPositions.length) {
      return;
    }

    final double cellX = _layout.columnPositions[displayColIndex];
    final double cellWidth = _layout.columnWidths[displayColIndex];
    final double cellY = _layout.rowPositions[result.visibleRowIndex];
    final double cellHeight = _layout.rowHeights[result.visibleRowIndex];

    final RenderBox? renderBox =
        _tableKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final double viewWidth = renderBox.size.width;
    final double viewHeight = renderBox.size.height;
    final double currentScale = _transformationController.value
        .getMaxScaleOnAxis();

    double targetX =
        -(cellX * currentScale) +
        (viewWidth / 2) -
        (cellWidth * currentScale / 2);
    double targetY =
        -(cellY * currentScale) +
        (viewHeight / 2) -
        (cellHeight * currentScale / 2);

    final double totalWidth =
        _layout.columnPositions.last + _layout.columnWidths.last;
    final double totalHeight =
        _layout.rowPositions.last + _layout.rowHeights.last;

    final double minX = viewWidth - (totalWidth * currentScale);
    final double minY = viewHeight - (totalHeight * currentScale);

    targetX = totalWidth * currentScale < viewWidth
        ? 0.0
        : targetX.clamp(minX, 0.0);
    targetY = totalHeight * currentScale < viewHeight
        ? 0.0
        : targetY.clamp(minY, 0.0);

    final Matrix4 translationMatrix = Matrix4.translationValues(
      targetX,
      targetY,
      0.0,
    );
    final Matrix4 scaleMatrix = Matrix4.diagonal3Values(
      currentScale,
      currentScale,
      1.0,
    );
    _transformationController.value = translationMatrix * scaleMatrix;
  }

  int _hitTestRow(double canvasY) =>
      PositionIndex.locate(_layout.rowPositions, canvasY);

  int _hitTestColumn(double canvasX) =>
      PositionIndex.locate(_layout.columnPositions, canvasX);

  void _commitCellEdit() {
    if (!_cellEditor.isEditing) return;

    final int visibleRow = _cellEditor.editingVisibleRowIndex!;
    final int rawCol = _cellEditor.editingRawColumnIndex!;
    final int rawRow = _layout.visibleToRawIndexMap[visibleRow];
    final String newValue = _cellEditor.textController.text;
    final String oldValue = rawCol < _rawCsvData[rawRow].length
        ? _rawCsvData[rawRow][rawCol]
        : '';
    final bool changed = oldValue != newValue;

    if (changed) {
      edit(EditIntent(CellPosition(visibleRow, rawCol), newValue));
    }

    setState(_cellEditor.stopEditing);

    if (changed) {
      _updateVisibleData();
    }
  }

  Offset _canvasPositionOf(Offset localPosition) {
    final double scale = _transformationController.value.getMaxScaleOnAxis();
    final double translationX = _transformationController.value.storage[12];
    final double translationY = _transformationController.value.storage[13];
    return Offset(
      (localPosition.dx - translationX) / scale,
      (localPosition.dy - translationY) / scale,
    );
  }

  bool _isCellInsideSelection(int row, int col) {
    if (!_selection.hasSelection ||
        _selection.start == null ||
        _selection.end == null) {
      return false;
    }

    final start = _selection.start!;
    final end = _selection.end!;

    final int minRow =
        start.visibleRowIndex < end.visibleRowIndex
            ? start.visibleRowIndex
            : end.visibleRowIndex;
    final int maxRow =
        start.visibleRowIndex > end.visibleRowIndex
            ? start.visibleRowIndex
            : end.visibleRowIndex;
    final int minCol =
        start.rawColumnIndex < end.rawColumnIndex
            ? start.rawColumnIndex
            : end.rawColumnIndex;
    final int maxCol =
        start.rawColumnIndex > end.rawColumnIndex
            ? start.rawColumnIndex
            : end.rawColumnIndex;

    return row >= minRow && row <= maxRow && col >= minCol && col <= maxCol;
  }

  void _handleTableTap(TapUpDetails details) {
    if (_layout.visibleData.isEmpty ||
        _layout.rowPositions.isEmpty ||
        _layout.columnWidths.isEmpty) {
      return;
    }

    if (_cellEditor.isEditing) {
      _commitCellEdit();
    }

    if (_isLongPress) {
      _isLongPress = false;
      return;
    }

    final canvas = _canvasPositionOf(details.localPosition);
    final int clickedVisibleRow = _hitTestRow(canvas.dy);
    final int clickedDisplayColIdx = _hitTestColumn(canvas.dx);
    final activeColumnOrder = _columns.activeColumnOrder;

    if (clickedVisibleRow < 0 ||
        clickedVisibleRow >= _layout.visibleData.length) {
      return;
    }
    if (clickedDisplayColIdx < 0 ||
        clickedDisplayColIdx >= activeColumnOrder.length) {
      return;
    }

    final int rawColIdx = activeColumnOrder[clickedDisplayColIdx];

    if (_selection.hasSelection) {
      setState(_selection.clear);
    }

    if (clickedDisplayColIdx == 0 && rawColIdx == 0 && clickedVisibleRow >= 2) {
      final int originalRawIdx =
          _layout.visibleToRawIndexMap[clickedVisibleRow];
      if (_collapse.isParent(originalRawIdx)) {
        _collapse.toggle(originalRawIdx);
        _updateVisibleData();
        return;
      }
    }

    if (clickedVisibleRow >= 2) {
      final int rawRowIndex = _layout.visibleToRawIndexMap[clickedVisibleRow];
      final String currentValue = rawColIdx < _rawCsvData[rawRowIndex].length
          ? _rawCsvData[rawRowIndex][rawColIdx]
          : '';

      final double cellX = _layout.columnPositions[clickedDisplayColIdx];
      final double textXOffset =
          (clickedDisplayColIdx == 0 &&
              rawColIdx == 0 &&
              _collapse.isParent(rawRowIndex))
          ? 32.0
          : 12.0;
      final double tapOffsetInCell = math.max(
        0.0,
        canvas.dx - cellX - textXOffset,
      );

      int targetCursorOffset = (tapOffsetInCell / _approxCharWidth).round();

      setState(() {
        _cellEditor.beginEditing(
          visibleRowIndex: clickedVisibleRow,
          rawColumnIndex: rawColIdx,
          currentValue: currentValue,
          cursorOffset: targetCursorOffset,
        );
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _cellEditor.focusNode.requestFocus();
      });
    }
  }

  void _openRowDiffDialog(int clickedRowIndex) {
    final headers = _rawCsvData.isNotEmpty 
        ? List<String>.from(_rawCsvData.first) 
        : <String>[];
    showCsvRowDiffSheet(
      context: context,
      clickedRowIndex: clickedRowIndex,
      visibleData: _layout.visibleData,
      activeColumnOrder: _columns.activeColumnOrder,
      headers: headers,
      theme: widget.theme,
      language: widget.language,
    );
  }

  void _handleTableLongPress(LongPressStartDetails details) {
    if (_layout.columnPositions.isEmpty || _layout.columnWidths.isEmpty) return;

    final canvas = _canvasPositionOf(details.localPosition);
    final int displayColIdx = _hitTestColumn(canvas.dx);
    final int clickedRowIdx = _hitTestRow(canvas.dy);
    final activeColumnOrder = _columns.activeColumnOrder;

    if (displayColIdx < 0 || displayColIdx >= activeColumnOrder.length) return;
    final rawColIdx = activeColumnOrder[displayColIdx];

    if (canvas.dy <= _layout.baseRowHeight) {
      setState(() => _columns.beginDrag(displayColIdx, canvas.dx));
      return;
    }

    if (clickedRowIdx >= 2) {
      _isLongPress = true;
      _wasDragged = false;

      final CellPosition clickedPos = CellPosition(clickedRowIdx, rawColIdx);

      final bool isInsideSelection = _isCellInsideSelection(
        clickedRowIdx,
        rawColIdx,
      );

      if (isInsideSelection && _selection.hasSelection) {
        return;
      } else {
        setState(() {
          _selection.begin(clickedPos);
          _cellEditor.stopEditing();
        });
      }

      _autoScroll.start(
        globalPosition: details.globalPosition,
        viewportKey: _tableKey,
        transformationController: _transformationController,
        columnPositions: _layout.columnPositions,
        columnWidths: _layout.columnWidths,
        rowPositions: _layout.rowPositions,
        rowHeights: _layout.rowHeights,
        shouldContinue: () => _selection.isSelectingArea,
        onTick: _updateSelectionFromGlobalPosition,
      );
      return;
    }

    _showColumnHeaderMenu(details.globalPosition, rawColIdx, clickedRowIdx);
  }

  void _showCellContextMenu(Offset globalPosition, int rowIndex, int colIndex) {
    int cellCount = 0;
    if (_selection.hasSelection &&
        _selection.start != null &&
        _selection.end != null) {
      cellCount = _selection.selectedCellCount(_columns.activeColumnOrder);
    }

    final isSingleCell = cellCount == 1;

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      color: widget.theme.surface,
      items: [
        PopupMenuItem(
          onTap: () {
            _isLongPress = false;
            _copySelectedAreaToClipboard();
          },
          child: Row(
            children: [
              Icon(
                Icons.copy,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _getString('csv_copy', 'Copy'),
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: () {
            _isLongPress = false;
            _pasteFromClipboard();
          },
          child: Row(
            children: [
              Icon(
                Icons.paste,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _getString('csv_paste', 'Paste'),
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: () {
            _isLongPress = false;
            _clearSelectedArea();
          },
          child: Row(
            children: [
              Icon(
                Icons.delete_outline,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _getString('csv_clearCells', 'Clear cells'),
                style: TextStyle(
                  color: widget.theme.textPrimary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        if (isSingleCell)
          PopupMenuItem(
            onTap: () {
              _isLongPress = false;
              _openRowDiffDialog(rowIndex);
            },
            child: Row(
              children: [
                Icon(
                  Icons.difference_outlined,
                  color: widget.theme.textSecondary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  _getString('csv_compareRow', 'Compare rows'),
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
      ],
    ).then((_) {
      _isLongPress = false;
    });
  }

  void _showColumnHeaderMenu(
    Offset globalPosition,
    int rawColIdx,
    int clickedRowIdx,
  ) {
    final List<String> headers = _rawCsvData.isNotEmpty 
        ? List<String>.from(_rawCsvData.first) 
        : <String>[];
    final colName = rawColIdx < headers.length && headers[rawColIdx].isNotEmpty
        ? headers[rawColIdx]
        : '${_getString('csv_column', 'Column')} ${rawColIdx + 1}';

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      color: widget.theme.surface,
      items: [
        PopupMenuItem(
          enabled: false,
          child: Text(
            '$colName (${_getString('csv_row', 'Row')} ${clickedRowIdx + 1})',
            style: TextStyle(
              color: widget.theme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        PopupMenuItem(
          onTap: () => _openRowDiffDialog(clickedRowIdx),
          child: Row(
            children: [
              Icon(
                Icons.difference_outlined,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _getString('csv_compareRow', 'Compare rows'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: () {
            setState(() => _columns.hide(rawColIdx));
            _updateVisibleData();
          },
          child: Row(
            children: [
              Icon(
                Icons.visibility_off_outlined,
                color: widget.theme.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _getString('csv_hideColumn', 'Hide column'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _updateSelectionFromGlobalPosition(Offset globalPosition) {
    final RenderBox? renderBox =
        _tableKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final Offset localPos = renderBox.globalToLocal(globalPosition);
    final canvas = _canvasPositionOf(localPos);

    int hoverRowIdx = 2;
    for (int r = 2; r < _layout.rowPositions.length; r++) {
      final double rTop = _layout.rowPositions[r];
      final double rBot = rTop + _layout.rowHeights[r];
      if (canvas.dy >= rTop && canvas.dy < rBot) {
        hoverRowIdx = r;
        break;
      } else if (canvas.dy >= rBot && r == _layout.rowPositions.length - 1) {
        hoverRowIdx = r;
      }
    }
    hoverRowIdx = hoverRowIdx.clamp(2, _layout.visibleData.length - 1);

    final int hoverDisplayColIdx = _hitTestColumn(canvas.dx);
    final activeColumnOrder = _columns.activeColumnOrder;

    if (hoverDisplayColIdx >= 0 &&
        hoverDisplayColIdx < activeColumnOrder.length) {
      final rawColIdx = activeColumnOrder[hoverDisplayColIdx];
      if (_selection.end?.visibleRowIndex != hoverRowIdx ||
          _selection.end?.rawColumnIndex != rawColIdx) {
        _wasDragged = true;
        setState(
          () => _selection.updateEnd(CellPosition(hoverRowIdx, rawColIdx)),
        );
      }
    }
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_selection.isSelectingArea && _selection.start != null) {
      _wasDragged = true;
      _autoScroll.updateLastPosition(details.globalPosition);
      _updateSelectionFromGlobalPosition(details.globalPosition);
      return;
    }

    if (!_columns.isDragging) return;

    final canvas = _canvasPositionOf(details.localPosition);
    setState(() => _columns.updateDragX(canvas.dx));

    final swapped = _columns.maybeSwapWithNeighbour(
      columnPositions: _layout.columnPositions,
      columnWidths: _layout.columnWidths,
      currentCanvasX: canvas.dx,
    );
    if (swapped) {
      _updateVisibleData();
    }
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    _autoScroll.stop();

    if (_selection.isSelectingArea) {
      setState(_selection.endDrag);
    }

    if (_isLongPress && !_wasDragged && _selection.hasSelection) {
      if (_selection.start != null && _selection.end != null) {
        final start = _selection.start!;
        final bool shouldShowMenu = _isCellInsideSelection(
          start.visibleRowIndex,
          start.rawColumnIndex,
        );

        if (shouldShowMenu) {
          if (mounted && _isLongPress) {
            _showCellContextMenu(
              details.globalPosition,
              start.visibleRowIndex,
              start.rawColumnIndex,
            );
          }
        } else {
          _isLongPress = false;
        }
      } else {
        _isLongPress = false;
      }
    } else {
      _isLongPress = false;
    }

    if (_columns.isDragging) {
      setState(_columns.endDrag);
    }
  }

  Future<void> _copySelectedAreaToClipboard() async {
    if (!_selection.hasSelection || _selection.start == null) {
      showEditorSnackBar(_getString('csv_noSelection', 'No selection'));
      return;
    }

    await _selection.copyToClipboard(
      _layout.visibleData,
      _columns.activeColumnOrder,
    );
    showEditorSnackBar(_getString('csv_copied', 'Copied'));
  }

  Future<void> _pasteFromClipboard() async {
    if (!_selection.hasSelection ||
        _selection.start == null ||
        _selection.end == null) {
      showEditorSnackBar(_getString('csv_noSelection', 'No selection'));
      return;
    }

    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data == null || data.text == null || data.text!.isEmpty) {
      showEditorSnackBar(_getString('csv_clipboardEmpty', 'Clipboard is empty'));
      return;
    }

    final String text = data.text!;
    final lines = text.split('\n').where((l) => l.isNotEmpty).toList();
    if (lines.isEmpty) {
      showEditorSnackBar(_getString('csv_clipboardEmpty', 'Clipboard is empty'));
      return;
    }

    String delimiter = '\t';
    if (!lines.any((l) => l.contains('\t'))) {
      delimiter = ',';
    }

    final List<List<String>> pasteData = [];
    for (var line in lines) {
      final cells = line.split(delimiter).map((s) => s.trim()).toList();
      pasteData.add(cells);
    }

    final start = _selection.start!;
    final end = _selection.end!;
    int minRow = start.visibleRowIndex < end.visibleRowIndex
        ? start.visibleRowIndex
        : end.visibleRowIndex;
    int maxRow = start.visibleRowIndex > end.visibleRowIndex
        ? start.visibleRowIndex
        : end.visibleRowIndex;
    int minCol = start.rawColumnIndex < end.rawColumnIndex
        ? start.rawColumnIndex
        : end.rawColumnIndex;
    int maxCol = start.rawColumnIndex > end.rawColumnIndex
        ? start.rawColumnIndex
        : end.rawColumnIndex;

    int selectedRows = maxRow - minRow + 1;
    int selectedCols = maxCol - minCol + 1;

    for (int r = 0; r < pasteData.length && r < selectedRows; r++) {
      for (int c = 0; c < pasteData[r].length && c < selectedCols; c++) {
        int rawRow = _layout.visibleToRawIndexMap[minRow + r];
        int rawCol = minCol + c;
        String val = pasteData[r][c];
        while (_rawCsvData[rawRow].length <= rawCol) {
          _rawCsvData[rawRow].add('');
        }
        _rawCsvData[rawRow][rawCol] = val;
      }
    }

    _updateVisibleData();
    showEditorSnackBar(_getString('csv_pasted', 'Pasted'));
  }

  void _clearSelectedArea() {
    if (!_selection.hasSelection || _selection.start == null) {
      showEditorSnackBar(_getString('csv_noSelection', 'No selection'));
      return;
    }

    _selection.clearSelectedCells(
      _rawCsvData,
      _layout.visibleToRawIndexMap,
      _columns.activeColumnOrder,
    );
    _updateVisibleData();
    showEditorSnackBar(_getString('csv_cleared', 'Cleared'));
  }

  void _toggleSearch(bool show) {
    if (isLoading) return;
    if (_cellEditor.isEditing) {
      _commitCellEdit();
    }

    setState(() => _isSearchFieldVisible = show);
    if (show) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _searchFocusNode.requestFocus(),
      );
    } else {
      _searchFocusNode.unfocus();
      _searchTextFieldController.clear();
      _search.clear();
    }
  }

  void _onInteractionStart() {
    _scrollTimer?.cancel();
    if (_isHeaderVisible) {
      setState(() {
        _isHeaderVisible = false;
        _isScrolling = true;
      });
    }
  }

  void _onInteractionUpdate() {
    if (!_isScrolling) {
      setState(() => _isScrolling = true);
    }
  }

  void _onInteractionEnd() {
    _scrollTimer?.cancel();
    _scrollTimer = Timer(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _isScrolling = false;
          _isHeaderVisible = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.theme.bg,
      body: SafeArea(
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.fastOutSlowIn,
              height: _isHeaderVisible ? 64.0 : 0.0,
              child: ClipRect(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _isHeaderVisible ? 1.0 : 0.0,
                  child: Container(
                    height: 64.0,
                    color: widget.theme.bg,
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    alignment: Alignment.center,
                    child: _buildTopBar(),
                  ),
                ),
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: widget.theme.textSecondary),
      );
    }
    if (errorMessage != null) {
      return Center(
        child: Text(
          '${_getString('csv_error', 'Error')}:\n$errorMessage',
          style: TextStyle(color: widget.theme.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (_layout.visibleData.isEmpty) {
      return Center(
        child: Text(
          _getString('csv_noData', 'No data'),
          style: TextStyle(color: widget.theme.textSecondary),
        ),
      );
    }
    return _buildTable();
  }

  Widget _buildTopBar() {
    return CsvEditorTopBar(
      fileName: widget.fileName,
      isLoading: isLoading,
      visibleRowCount: _layout.visibleData.length,
      selectedCellCount: _selection.hasSelection &&
              _selection.start != null &&
              _selection.end != null
          ? _selection.selectedCellCount(_columns.activeColumnOrder)
          : 0,
      isSearchFieldVisible: _isSearchFieldVisible,
      searchTextController: _searchTextFieldController,
      searchFocusNode: _searchFocusNode,
      searchController: _search,
      theme: widget.theme,
      language: widget.language,
      onSearchChanged: (value) => _search.performSearch(
        value,
        _layout.visibleData,
        _columns.activeColumnOrder,
      ),
      onToggleSearch: _toggleSearch,
      onSave: save,
      onShowColumnSettings: () {
        final List<String> headers = _rawCsvData.isNotEmpty 
            ? List<String>.from(_rawCsvData.first) 
            : <String>[];
        showCsvColumnSettingsSheet(
          context: context,
          columns: _columns,
          headers: headers,
          theme: widget.theme,
          language: widget.language,
          onChanged: _updateVisibleData,
        );
      },
      onClose: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildTable() {
    CsvActiveEdit? activeEdit;
    double leftPadding = 12.0;

    if (_cellEditor.isEditing) {
      final int visibleRow = _cellEditor.editingVisibleRowIndex!;
      final int rawCol = _cellEditor.editingRawColumnIndex!;
      final int displayIdx = _columns.activeColumnOrder.indexOf(rawCol);

      if (displayIdx != -1 && visibleRow < _layout.rowPositions.length) {
        final int rawRowIndex = _layout.visibleToRawIndexMap[visibleRow];
        if (displayIdx == 0 && rawCol == 0 && _collapse.isParent(rawRowIndex)) {
          leftPadding = 32.0;
        }
        activeEdit = CsvActiveEdit(
          x: _layout.columnPositions[displayIdx],
          y: _layout.rowPositions[visibleRow],
          width: _layout.columnWidths[displayIdx],
          height: _layout.rowHeights[visibleRow],
          leftPadding: leftPadding,
        );
      }
    }

    return CsvEditorTable(
      tableKey: _tableKey,
      transformationController: _transformationController,
      visibleData: _layout.visibleData,
      activeColumnOrder: _columns.activeColumnOrder,
      columnWidths: _layout.columnWidths,
      columnPositions: _layout.columnPositions,
      rowHeights: _layout.rowHeights,
      rowPositions: _layout.rowPositions,
      textPainterCache: _textPainterCache,
      arrayItemHeight: _layout.arrayItemHeight,
      visibleToRawIndexMap: _layout.visibleToRawIndexMap,
      parentRowIndices: _collapse.parentRowIndices,
      collapsedRows: _collapse.collapsedRows,
      searchController: _search,
      draggingDisplayColIndex: _columns.draggingDisplayColIndex,
      dragCanvasX: _columns.dragCanvasX,
      editingRawColumnIndex: _cellEditor.editingRawColumnIndex,
      editingVisibleRowIndex: _cellEditor.editingVisibleRowIndex,
      selectionStart: _selection.start,
      selectionEnd: _selection.end,
      isSelectingArea: _selection.isSelectingArea,
      theme: widget.theme,
      language: widget.language,
      onTapUp: _handleTableTap,
      onLongPressStart: _handleTableLongPress,
      onLongPressMoveUpdate: _handleLongPressMoveUpdate,
      onLongPressEnd: _handleLongPressEnd,
      onInteractionStart: _onInteractionStart,
      onInteractionUpdate: _onInteractionUpdate,
      onInteractionEnd: _onInteractionEnd,
      activeEdit: activeEdit,
      cellEditTextController: _cellEditor.textController,
      cellEditFocusNode: _cellEditor.focusNode,
      onCellEditSubmitted: _commitCellEdit,
    );
  }
}