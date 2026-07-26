import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';
import '../../core/constants/strings.dart';
import '../../core/theme/app_theme.dart';

class SearchResult {
  final int visibleRowIndex;
  final int columnIndex;
  final String text;

  SearchResult({
    required this.visibleRowIndex,
    required this.columnIndex,
    required this.text,
  });
}

class CellPosition {
  final int visibleRowIndex;
  final int rawColumnIndex;

  const CellPosition(this.visibleRowIndex, this.rawColumnIndex);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is CellPosition &&
            runtimeType == other.runtimeType &&
            visibleRowIndex == other.visibleRowIndex &&
            rawColumnIndex == other.rawColumnIndex);
  }

  @override
  int get hashCode => visibleRowIndex.hashCode ^ rawColumnIndex.hashCode;
}

class CsvSearchController extends ChangeNotifier {
  final List<SearchResult> _results = [];
  int _currentIndex = -1;
  String _currentQuery = '';

  List<SearchResult> get results => _results;
  int get currentIndex => _currentIndex;
  String get currentQuery => _currentQuery;
  bool get hasResults => _results.isNotEmpty;

  void performSearch(
    String query,
    List<List<String>> visibleData,
    List<int> columnOrder,
  ) {
    _results.clear();
    _currentQuery = query.trim().toLowerCase();
    _currentIndex = -1;

    if (_currentQuery.isEmpty) {
      notifyListeners();
      return;
    }

    for (int r = 0; r < visibleData.length; r++) {
      for (
        int displayColIdx = 0;
        displayColIdx < columnOrder.length;
        displayColIdx++
      ) {
        final rawColIdx = columnOrder[displayColIdx];
        if (rawColIdx < visibleData[r].length) {
          final cellText = visibleData[r][rawColIdx];
          if (cellText.toLowerCase().contains(_currentQuery)) {
            _results.add(
              SearchResult(
                visibleRowIndex: r,
                columnIndex: rawColIdx,
                text: cellText,
              ),
            );
          }
        }
      }
    }

    if (_results.isNotEmpty) {
      _currentIndex = 0;
    }
    notifyListeners();
  }

  void next() {
    if (_results.isEmpty) {
      return;
    }
    _currentIndex = (_currentIndex + 1) % _results.length;
    notifyListeners();
  }

  void previous() {
    if (_results.isEmpty) {
      return;
    }
    _currentIndex = (_currentIndex - 1 + _results.length) % _results.length;
    notifyListeners();
  }

  void clear() {
    _results.clear();
    _currentIndex = -1;
    _currentQuery = '';
    notifyListeners();
  }
}

class CsvEditorScreen extends StatefulWidget {
  final String fileName;
  final String filePath;
  final AppTheme theme;
  final AppLanguage language;

  const CsvEditorScreen({
    super.key,
    required this.fileName,
    required this.filePath,
    required this.theme,
    required this.language,
  });

  @override
  State<CsvEditorScreen> createState() => _CsvEditorScreenState();
}

class _CsvEditorScreenState extends State<CsvEditorScreen> {
  final GlobalKey _tableKey = GlobalKey();

  List<List<String>> _rawCsvData = [];
  List<List<String>> _visibleCsvData = [];
  final List<int> _visibleToRawIndexMap = [];
  final Map<int, bool> _collapsedRows = {};
  final Set<int> _parentRowIndices = {};

  bool _isLoading = true;
  String? _errorMessage;

  final double _minColumnWidth = 100.0;
  final double _maxColumnWidth = 380.0;
  final double _baseRowHeight = 44.0;
  final double _arrayItemHeight = 24.0;

  final List<double> _rowHeights = [];
  final List<double> _rowPositions = [];
  final List<double> _columnWidths = [];
  final List<double> _columnPositions = [];

  int _totalColumnCount = 0;
  List<int> _columnOrder = [];
  final Set<int> _hiddenColumns = {};

  int? _draggingDisplayColIndex;
  double? _dragCanvasX;

  CellPosition? _selectionStart;
  CellPosition? _selectionEnd;
  bool _isSelectingArea = false;
  Timer? _autoScrollTimer;
  Offset? _lastDragGlobalPosition;
  double _scrollAcceleration = 1.0;

  final TransformationController _transformationController =
      TransformationController();
  final Map<String, TextPainter> _textPainterCache = {};

  final CsvSearchController _searchController = CsvSearchController();
  final TextEditingController _searchTextFieldController =
      TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFieldVisible = false;

  bool _isScrolling = false;
  Timer? _scrollTimer;
  bool _isHeaderVisible = true;

  int? _editingVisibleRowIndex;
  int? _editingRawColumnIndex;
  final TextEditingController _cellEditingController = TextEditingController();
  final FocusNode _cellEditingFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _cellEditingFocusNode.addListener(() {
      if (!_cellEditingFocusNode.hasFocus) {
        _saveInPlaceCellEdit();
      }
    });
    _loadCsvContent();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _transformationController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchTextFieldController.dispose();
    _searchFocusNode.dispose();
    _cellEditingController.dispose();
    _cellEditingFocusNode.dispose();
    _textPainterCache.clear();
    _scrollTimer?.cancel();
    super.dispose();
  }

  void _clearSelection() {
    if (_selectionStart != null || _selectionEnd != null) {
      setState(() {
        _selectionStart = null;
        _selectionEnd = null;
      });
    }
  }

  void _onSearchChanged() {
    setState(() {});
    if (_searchController.hasResults && _searchController.currentIndex != -1) {
      _scrollToSearchResult(
        _searchController.results[_searchController.currentIndex],
      );
    }
  }

  void _scrollToSearchResult(SearchResult result) {
    final displayColIndex = _columnOrder.indexOf(result.columnIndex);
    if (displayColIndex == -1) {
      return;
    }

    if (_rowPositions.isEmpty ||
        _columnPositions.isEmpty ||
        result.visibleRowIndex >= _rowPositions.length ||
        displayColIndex >= _columnPositions.length) {
      return;
    }

    final double cellX = _columnPositions[displayColIndex];
    final double cellWidth = _columnWidths[displayColIndex];
    final double cellY = _rowPositions[result.visibleRowIndex];
    final double cellHeight = _rowHeights[result.visibleRowIndex];

    final RenderBox? renderBox =
        _tableKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }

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

    final double totalWidth = _columnPositions.last + _columnWidths.last;
    final double totalHeight = _rowPositions.last + _rowHeights.last;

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

  void _updateVisibleData() {
    if (_rawCsvData.isEmpty) {
      return;
    }

    List<List<String>> filtered = [];
    _visibleToRawIndexMap.clear();

    filtered.add(_rawCsvData[0]);
    _visibleToRawIndexMap.add(0);

    if (_rawCsvData.length > 1) {
      filtered.add(_rawCsvData[1]);
      _visibleToRawIndexMap.add(1);
    }

    bool isCurrentParentCollapsed = false;

    for (int r = 2; r < _rawCsvData.length; r++) {
      final row = _rawCsvData[r];
      final bool hasName = row.isNotEmpty && row[0].trim().isNotEmpty;

      if (hasName) {
        isCurrentParentCollapsed = _collapsedRows[r] ?? false;
        filtered.add(row);
        _visibleToRawIndexMap.add(r);
      } else {
        if (!isCurrentParentCollapsed) {
          filtered.add(row);
          _visibleToRawIndexMap.add(r);
        }
      }
    }

    if (_columnOrder.isEmpty && filtered.isNotEmpty) {
      _totalColumnCount = 0;
      for (final row in filtered) {
        if (row.length > _totalColumnCount) {
          _totalColumnCount = row.length;
        }
      }
      _columnOrder = List.generate(_totalColumnCount, (i) => i);
    }

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();

    _columnWidths.clear();
    _columnPositions.clear();

    double currentX = 0.0;
    final sampleSize = math.min(filtered.length, 100);

    for (int i = 0; i < activeColumnOrder.length; i++) {
      final c = activeColumnOrder[i];
      double maxCellWidth = _minColumnWidth;

      for (int r = 0; r < sampleSize; r++) {
        if (c >= filtered[r].length) {
          continue;
        }

        final cellText = filtered[r][c];
        if (cellText.isEmpty) {
          continue;
        }

        if (cellText.startsWith('ARRAY:')) {
          final items = cellText.substring(6).split('|');
          for (final item in items) {
            final double estimatedWidth = item.length * 8.0 + 32.0;
            if (estimatedWidth > maxCellWidth) {
              maxCellWidth = estimatedWidth;
            }
          }
        } else {
          final isHeader = r == 0;
          final isTypeRow = r == 1;
          final extraIndent = (c == 0 && !isHeader && !isTypeRow) ? 32.0 : 24.0;
          final double estimatedWidth = cellText.length * 8.5 + extraIndent;

          if (estimatedWidth > maxCellWidth) {
            maxCellWidth = estimatedWidth;
          }
        }
      }

      final double finalColWidth = maxCellWidth.clamp(
        _minColumnWidth,
        _maxColumnWidth,
      );
      _columnWidths.add(finalColWidth);
      _columnPositions.add(currentX);
      currentX += finalColWidth;
    }

    _rowHeights.clear();
    _rowPositions.clear();
    double currentY = 0.0;

    for (int r = 0; r < filtered.length; r++) {
      _rowPositions.add(currentY);

      if (r == 0 || r == 1) {
        _rowHeights.add(_baseRowHeight);
        currentY += _baseRowHeight;
        continue;
      }

      double maxCellContentHeight = _baseRowHeight;

      for (
        int displayIdx = 0;
        displayIdx < activeColumnOrder.length;
        displayIdx++
      ) {
        final rawColIdx = activeColumnOrder[displayIdx];
        if (rawColIdx >= filtered[r].length) {
          continue;
        }

        final cellText = filtered[r][rawColIdx];
        if (cellText.isEmpty) {
          continue;
        }

        final double availableColWidth = _columnWidths[displayIdx];

        if (cellText.startsWith('ARRAY:')) {
          final count = cellText.substring(6).split('|').length;
          final double arrayHeight = (count * _arrayItemHeight) + 16.0;
          if (arrayHeight > maxCellContentHeight) {
            maxCellContentHeight = arrayHeight;
          }
        } else {
          final extraIndent = (displayIdx == 0 && rawColIdx == 0) ? 32.0 : 24.0;
          final double maxTextWidth = math.max(
            10.0,
            availableColWidth - extraIndent,
          );

          final int charCapacity = (maxTextWidth / 7.5).floor();
          if (charCapacity > 0 && cellText.length > charCapacity) {
            final int estimatedLines = (cellText.length / charCapacity).ceil();
            final double calculatedCellHeight = (estimatedLines * 16.0) + 20.0;
            if (calculatedCellHeight > maxCellContentHeight) {
              maxCellContentHeight = calculatedCellHeight;
            }
          }
        }
      }

      _rowHeights.add(maxCellContentHeight);
      currentY += maxCellContentHeight;
    }

    _textPainterCache.clear();

    setState(() {
      _visibleCsvData = filtered;
    });

    if (_searchTextFieldController.text.isNotEmpty) {
      _searchController.performSearch(
        _searchTextFieldController.text,
        _visibleCsvData,
        activeColumnOrder,
      );
    }
  }

  static List<List<String>> _parseAndGroupCsvInBackground(String content) {
    final normalizedContent = content
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    final parsedRaw = const CsvToListConverter(
      shouldParseNumbers: false,
      allowInvalid: true,
      eol: '\n',
    ).convert(normalizedContent);

    if (parsedRaw.isEmpty) {
      return [];
    }

    final List<List<String>> stringMatrix = parsedRaw.map((row) {
      return row.map((cell) => cell?.toString() ?? '').toList();
    }).toList();

    final List<String> headers = stringMatrix.first;
    final List<Map<String, dynamic>> arrayDefinitions = [];

    int i = 0;
    while (i < headers.length) {
      final String headerName = headers[i].trim();
      if (headerName.isNotEmpty) {
        int startIdx = i;
        int endIdx = i;
        while (endIdx + 1 < headers.length &&
            headers[endIdx + 1].trim().isEmpty) {
          endIdx++;
        }
        arrayDefinitions.add({
          'name': headerName,
          'start': startIdx,
          'end': endIdx,
          'isArray': endIdx > startIdx,
        });
        i = endIdx + 1;
      } else {
        arrayDefinitions.add({
          'name': '',
          'start': i,
          'end': i,
          'isArray': false,
        });
        i++;
      }
    }

    final List<List<String>> optimizedMatrix = [];
    for (final row in stringMatrix) {
      final List<String> optimizedRow = [];
      for (final def in arrayDefinitions) {
        final int start = def['start'];
        final int end = def['end'];

        if (def['isArray']) {
          final List<String> items = [];
          for (int k = start; k <= end; k++) {
            if (k < row.length) {
              final val = row[k].trim();
              if (val.isNotEmpty) {
                items.add(val);
              }
            }
          }
          optimizedRow.add(items.isEmpty ? '' : 'ARRAY:${items.join("|")}');
        } else {
          optimizedRow.add(start < row.length ? row[start] : '');
        }
      }
      optimizedMatrix.add(optimizedRow);
    }
    return optimizedMatrix;
  }

  void _loadCsvContent() async {
    try {
      final file = File(widget.filePath);
      if (!await file.exists()) {
        throw 'Файл не найден: ${widget.filePath}';
      }

      final rawContent = await file.readAsString();
      final parsed = await compute(_parseAndGroupCsvInBackground, rawContent);

      _rawCsvData = parsed;

      _parentRowIndices.clear();
      int lastParentIdx = -1;
      for (int r = 2; r < _rawCsvData.length; r++) {
        final row = _rawCsvData[r];
        if (row.isNotEmpty && row[0].trim().isNotEmpty) {
          lastParentIdx = r;
        } else if (lastParentIdx != -1) {
          _parentRowIndices.add(lastParentIdx);
        }
      }

      _updateVisibleData();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  String _convertToCsvWithArrays(List<List<String>> data) {
    if (data.isEmpty) {
      return '';
    }

    int maxCols = 0;
    for (final row in data) {
      if (row.length > maxCols) {
        maxCols = row.length;
      }
    }

    final List<List<String>> expandedMatrix = [];
    for (final row in data) {
      final List<String> expandedRow = [];
      for (int c = 0; c < maxCols; c++) {
        final cell = c < row.length ? row[c] : '';
        if (cell.startsWith('ARRAY:')) {
          final items = cell.substring(6).split('|');
          expandedRow.addAll(items);
        } else {
          expandedRow.add(cell);
        }
      }
      expandedMatrix.add(expandedRow);
    }

    final StringBuffer sb = StringBuffer();
    for (int r = 0; r < expandedMatrix.length; r++) {
      final row = expandedMatrix[r];
      final List<String> quotedFields = [];
      for (final cell in row) {
        String escaped = cell.replaceAll('"', '""');
        quotedFields.add('"$escaped"');
      }
      sb.write(quotedFields.join(','));
      if (r < expandedMatrix.length - 1) {
        sb.write('\n');
      }
    }
    return sb.toString();
  }

  Future<void> _saveCsvToFile() async {
    if (_editingVisibleRowIndex != null) {
      _saveInPlaceCellEdit();
    }

    if (_rawCsvData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.get('csv_noData', widget.language)),
          duration: const Duration(seconds: 2),
          backgroundColor: widget.theme.surface,
        ),
      );
      return;
    }

    try {
      final String csvContent = _convertToCsvWithArrays(_rawCsvData);
      final File targetFile = File(widget.filePath);
      if (!await targetFile.parent.exists()) {
        await targetFile.parent.create(recursive: true);
      }
      await targetFile.writeAsString(csvContent, flush: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${AppStrings.get('csv_saveError', widget.language)}: $e',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 4),
            backgroundColor: widget.theme.surface,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: Colors.red.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
          ),
        );
      }
    }
  }

  void _saveInPlaceCellEdit() {
    if (_editingVisibleRowIndex == null || _editingRawColumnIndex == null) {
      return;
    }

    final int rawRowIndex = _visibleToRawIndexMap[_editingVisibleRowIndex!];
    final String newValue = _cellEditingController.text;

    while (_rawCsvData[rawRowIndex].length <= _editingRawColumnIndex!) {
      _rawCsvData[rawRowIndex].add('');
    }

    if (_rawCsvData[rawRowIndex][_editingRawColumnIndex!] != newValue) {
      _rawCsvData[rawRowIndex][_editingRawColumnIndex!] = newValue;
      _updateVisibleData();
    }

    setState(() {
      _editingVisibleRowIndex = null;
      _editingRawColumnIndex = null;
    });

    _cellEditingFocusNode.unfocus();
  }

  void _handleTableTap(TapUpDetails details) {
    if (_visibleCsvData.isEmpty ||
        _rowPositions.isEmpty ||
        _columnWidths.isEmpty) {
      return;
    }

    if (_editingVisibleRowIndex != null) {
      _saveInPlaceCellEdit();
    }

    final double scale = _transformationController.value.getMaxScaleOnAxis();
    final double translationX = _transformationController.value.storage[12];
    final double translationY = _transformationController.value.storage[13];

    final double canvasX = (details.localPosition.dx - translationX) / scale;
    final double canvasY = (details.localPosition.dy - translationY) / scale;

    final int clickedVisibleRow = _binarySearchRow(canvasY);
    final int clickedDisplayColIdx = _binarySearchColumn(canvasX);

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();

    if (clickedVisibleRow < 0 || clickedVisibleRow >= _visibleCsvData.length) {
      return;
    }
    if (clickedDisplayColIdx < 0 ||
        clickedDisplayColIdx >= activeColumnOrder.length) {
      return;
    }

    final int rawColIdx = activeColumnOrder[clickedDisplayColIdx];

    if (_selectionStart != null) {
      _clearSelection();
    }

    if (clickedDisplayColIdx == 0 && rawColIdx == 0 && clickedVisibleRow >= 2) {
      int originalRawIdx = _visibleToRawIndexMap[clickedVisibleRow];

      if (_parentRowIndices.contains(originalRawIdx)) {
        final bool isCurrentlyCollapsed =
            _collapsedRows[originalRawIdx] ?? false;
        _collapsedRows[originalRawIdx] = !isCurrentlyCollapsed;
        _updateVisibleData();
        return;
      }
    }

    if (clickedVisibleRow >= 2) {
      final int rawRowIndex = _visibleToRawIndexMap[clickedVisibleRow];
      final String currentValue = (rawColIdx < _rawCsvData[rawRowIndex].length)
          ? _rawCsvData[rawRowIndex][rawColIdx]
          : '';

      final double cellX = _columnPositions[clickedDisplayColIdx];
      final double textXOffset =
          (clickedDisplayColIdx == 0 &&
              rawColIdx == 0 &&
              _parentRowIndices.contains(rawRowIndex))
          ? 32.0
          : 12.0;
      final double tapOffsetInCell = math.max(
        0.0,
        canvasX - cellX - textXOffset,
      );

      const double approxCharWidth = 7.8;
      int targetCursorOffset = (tapOffsetInCell / approxCharWidth).round();
      targetCursorOffset = targetCursorOffset.clamp(0, currentValue.length);

      setState(() {
        _editingVisibleRowIndex = clickedVisibleRow;
        _editingRawColumnIndex = rawColIdx;

        _cellEditingController.text = currentValue;
        _cellEditingController.selection = TextSelection.collapsed(
          offset: targetCursorOffset,
        );
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _cellEditingFocusNode.requestFocus();
      });
    }
  }

  void _openRowDiffDialog(int clickedRowIndex) {
    if (clickedRowIndex < 0 || clickedRowIndex >= _visibleCsvData.length) {
      return;
    }

    final currentRow = _visibleCsvData[clickedRowIndex];
    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();
    final List<String> headers = _rawCsvData.isNotEmpty
        ? _rawCsvData.first
        : [];

    int compareRowIndex = clickedRowIndex > 2
        ? clickedRowIndex - 1
        : (clickedRowIndex + 1 < _visibleCsvData.length
              ? clickedRowIndex + 1
              : clickedRowIndex);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final compareRow = _visibleCsvData[compareRowIndex];

            final StringBuffer oldBuffer = StringBuffer();
            final StringBuffer newBuffer = StringBuffer();

            for (final colIdx in activeColumnOrder) {
              final colName =
                  colIdx < headers.length && headers[colIdx].isNotEmpty
                  ? headers[colIdx]
                  : AppStrings.get(
                      'csv_column',
                      widget.language,
                      args: ['${colIdx + 1}'],
                    );

              final valOld = colIdx < compareRow.length
                  ? compareRow[colIdx]
                  : '';
              final valNew = colIdx < currentRow.length
                  ? currentRow[colIdx]
                  : '';

              oldBuffer.writeln('$colName: $valOld');
              newBuffer.writeln('$colName: $valNew');
            }

            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.85,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    color: widget.theme.bg,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.get(
                                'csv_rowDiffTitle',
                                widget.language,
                                args: ['${clickedRowIndex + 1}'],
                              ),
                              style: TextStyle(
                                color: widget.theme.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.get(
                                'csv_rowDiffCompare',
                                widget.language,
                                args: ['${compareRowIndex + 1}'],
                              ),
                              style: TextStyle(
                                color: widget.theme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        PopupMenuButton<int>(
                          icon: Icon(
                            Icons.swap_vert,
                            color: widget.theme.textSecondary,
                          ),
                          tooltip: AppStrings.get(
                            'csv_rowDiffChoose',
                            widget.language,
                          ),
                          onSelected: (selectedIdx) {
                            setModalState(() {
                              compareRowIndex = selectedIdx;
                            });
                          },
                          itemBuilder: (context) {
                            return List.generate(
                              math.min(50, _visibleCsvData.length),
                              (i) {
                                return PopupMenuItem(
                                  value: i,
                                  child: Text(
                                    AppStrings.get(
                                      'csv_row',
                                      widget.language,
                                      args: [
                                        '${i + 1} (${_visibleCsvData[i].first})',
                                      ],
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RowDiffViewWidget(
                      oldText: oldBuffer.toString(),
                      newText: newBuffer.toString(),
                      theme: widget.theme,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _handleTableLongPress(LongPressStartDetails details) {
    if (_columnPositions.isEmpty || _columnWidths.isEmpty) {
      return;
    }

    final double scale = _transformationController.value.getMaxScaleOnAxis();
    final double translationX = _transformationController.value.storage[12];
    final double translationY = _transformationController.value.storage[13];

    final double canvasX = (details.localPosition.dx - translationX) / scale;
    final double canvasY = (details.localPosition.dy - translationY) / scale;

    final int displayColIdx = _binarySearchColumn(canvasX);
    final int clickedRowIdx = _binarySearchRow(canvasY);

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();

    if (displayColIdx >= 0 && displayColIdx < activeColumnOrder.length) {
      final rawColIdx = activeColumnOrder[displayColIdx];

      if (canvasY <= _baseRowHeight) {
        setState(() {
          _draggingDisplayColIndex = displayColIdx;
          _dragCanvasX = canvasX;
        });
        return;
      }

      if (clickedRowIdx >= 2) {
        setState(() {
          _isSelectingArea = true;
          _selectionStart = CellPosition(clickedRowIdx, rawColIdx);
          _selectionEnd = CellPosition(clickedRowIdx, rawColIdx);
          _editingVisibleRowIndex = null;
          _editingRawColumnIndex = null;
          _scrollAcceleration = 1.0;
        });
        _startAutoScrollIfNeeded(details.globalPosition);
        return;
      }

      final headers = _rawCsvData.isNotEmpty ? _rawCsvData.first : [];
      final colName =
          (rawColIdx < headers.length && headers[rawColIdx].isNotEmpty)
          ? headers[rawColIdx]
          : AppStrings.get(
              'csv_column',
              widget.language,
              args: ['${rawColIdx + 1}'],
            );

      showMenu(
        context: context,
        position: RelativeRect.fromLTRB(
          details.globalPosition.dx,
          details.globalPosition.dy,
          details.globalPosition.dx + 1,
          details.globalPosition.dy + 1,
        ),
        color: widget.theme.surface,
        items: [
          PopupMenuItem(
            enabled: false,
            child: Text(
              '$colName (${AppStrings.get('csv_row', widget.language, args: ['${clickedRowIdx + 1}'])})',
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
                  AppStrings.get('csv_compareRow', widget.language),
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
              if (activeColumnOrder.length > 1) {
                setState(() {
                  _hiddenColumns.add(rawColIdx);
                });
                _updateVisibleData();
              }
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
                  AppStrings.get('csv_hideColumn', widget.language),
                  style: TextStyle(
                    color: widget.theme.textPrimary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
  }

  void _startAutoScrollIfNeeded(Offset globalPosition) {
    _lastDragGlobalPosition = globalPosition;
    if (_autoScrollTimer != null && _autoScrollTimer!.isActive) {
      return;
    }

    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 16), (
      timer,
    ) {
      if (!_isSelectingArea || _lastDragGlobalPosition == null) {
        timer.cancel();
        _scrollAcceleration = 1.0;
        return;
      }

      final RenderBox? renderBox =
          _tableKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox == null) {
        return;
      }

      final Offset localPos = renderBox.globalToLocal(_lastDragGlobalPosition!);
      final double width = renderBox.size.width;
      final double height = renderBox.size.height;

      const double edgeZone = 60.0;
      const double maxSpeed = 16.0;

      double targetDx = 0.0;
      double targetDy = 0.0;
      bool isBeyondEdge = false;

      if (localPos.dy < edgeZone) {
        targetDy = maxSpeed * (1.0 - (localPos.dy / edgeZone));
        isBeyondEdge = true;
      } else if (localPos.dy > height - edgeZone) {
        final double bottomDepth =
            (localPos.dy - (height - edgeZone)) / edgeZone;
        targetDy = -maxSpeed * bottomDepth.clamp(0.0, 1.0);
        isBeyondEdge = true;
      }

      if (localPos.dx < edgeZone) {
        targetDx = maxSpeed * (1.0 - (localPos.dx / edgeZone));
        isBeyondEdge = true;
      } else if (localPos.dx > width - edgeZone) {
        final double rightDepth = (localPos.dx - (width - edgeZone)) / edgeZone;
        targetDx = -maxSpeed * rightDepth.clamp(0.0, 1.0);
        isBeyondEdge = true;
      }

      if (isBeyondEdge) {
        _scrollAcceleration = math.min(3.0, _scrollAcceleration + 0.05);
        final double stepX = targetDx * _scrollAcceleration;
        final double stepY = targetDy * _scrollAcceleration;

        final Matrix4 matrix = _transformationController.value;
        final double currentX = matrix.storage[12];
        final double currentY = matrix.storage[13];
        final double scale = matrix.getMaxScaleOnAxis();

        final double totalWidth =
            (_columnPositions.isNotEmpty
                ? _columnPositions.last + _columnWidths.last
                : width) *
            scale;
        final double totalHeight =
            (_rowPositions.isNotEmpty
                ? _rowPositions.last + _rowHeights.last
                : height) *
            scale;

        final double minX = width - totalWidth;
        final double minY = height - totalHeight;

        final double newX = totalWidth < width
            ? 0.0
            : (currentX + stepX).clamp(minX, 0.0);
        final double newY = totalHeight < height
            ? 0.0
            : (currentY + stepY).clamp(minY, 0.0);

        _transformationController.value = Matrix4.identity()
          ..scale(scale)
          ..translate(newX / scale, newY / scale);
      } else {
        _scrollAcceleration = 1.0;
      }

      _updateSelectionFromGlobalPosition(_lastDragGlobalPosition!);
    });
  }

  void _updateSelectionFromGlobalPosition(Offset globalPosition) {
    final RenderBox? renderBox =
        _tableKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }

    final Offset localPos = renderBox.globalToLocal(globalPosition);
    final double scale = _transformationController.value.getMaxScaleOnAxis();
    final double translationX = _transformationController.value.storage[12];
    final double translationY = _transformationController.value.storage[13];

    final double canvasX = (localPos.dx - translationX) / scale;
    final double canvasY = (localPos.dy - translationY) / scale;

    int hoverRowIdx = 2;
    for (int r = 2; r < _rowPositions.length; r++) {
      final double rTop = _rowPositions[r];
      final double rBot = rTop + _rowHeights[r];
      if (canvasY >= rTop && canvasY < rBot) {
        hoverRowIdx = r;
        break;
      } else if (canvasY >= rBot && r == _rowPositions.length - 1) {
        hoverRowIdx = r;
      }
    }
    hoverRowIdx = hoverRowIdx.clamp(2, _visibleCsvData.length - 1);

    final int hoverDisplayColIdx = _binarySearchColumn(canvasX);
    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();

    if (hoverDisplayColIdx >= 0 &&
        hoverDisplayColIdx < activeColumnOrder.length) {
      final rawColIdx = activeColumnOrder[hoverDisplayColIdx];
      if (_selectionEnd?.visibleRowIndex != hoverRowIdx ||
          _selectionEnd?.rawColumnIndex != rawColIdx) {
        setState(() {
          _selectionEnd = CellPosition(hoverRowIdx, rawColIdx);
        });
      }
    }
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_isSelectingArea && _selectionStart != null) {
      _lastDragGlobalPosition = details.globalPosition;
      _updateSelectionFromGlobalPosition(details.globalPosition);
      return;
    }

    if (_draggingDisplayColIndex == null) {
      return;
    }

    final double scale = _transformationController.value.getMaxScaleOnAxis();
    final double translationX = _transformationController.value.storage[12];
    final double currentCanvasX =
        (details.localPosition.dx - translationX) / scale;

    setState(() {
      _dragCanvasX = currentCanvasX;
    });

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();
    final int currentDisplayIdx = _draggingDisplayColIndex!;

    if (currentDisplayIdx > 0) {
      final double prevColBoundary =
          _columnPositions[currentDisplayIdx - 1] +
          (_columnWidths[currentDisplayIdx - 1] * 0.35);
      if (currentCanvasX < prevColBoundary) {
        final rawCurrent = activeColumnOrder[currentDisplayIdx];
        final rawPrev = activeColumnOrder[currentDisplayIdx - 1];

        final idxCurrentInOrder = _columnOrder.indexOf(rawCurrent);
        final idxPrevInOrder = _columnOrder.indexOf(rawPrev);

        _columnOrder[idxCurrentInOrder] = rawPrev;
        _columnOrder[idxPrevInOrder] = rawCurrent;

        _draggingDisplayColIndex = currentDisplayIdx - 1;
        _updateVisibleData();
        return;
      }
    }

    if (currentDisplayIdx < activeColumnOrder.length - 1) {
      final double nextColBoundary =
          _columnPositions[currentDisplayIdx + 1] +
          (_columnWidths[currentDisplayIdx + 1] * 0.65);
      if (currentCanvasX > nextColBoundary) {
        final rawCurrent = activeColumnOrder[currentDisplayIdx];
        final rawNext = activeColumnOrder[currentDisplayIdx + 1];

        final idxCurrentInOrder = _columnOrder.indexOf(rawCurrent);
        final idxNextInOrder = _columnOrder.indexOf(rawNext);

        _columnOrder[idxCurrentInOrder] = rawNext;
        _columnOrder[idxNextInOrder] = rawCurrent;

        _draggingDisplayColIndex = currentDisplayIdx + 1;
        _updateVisibleData();
        return;
      }
    }
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    _autoScrollTimer?.cancel();
    _lastDragGlobalPosition = null;
    _scrollAcceleration = 1.0;

    if (_isSelectingArea) {
      setState(() {
        _isSelectingArea = false;
      });
    }

    if (_draggingDisplayColIndex != null) {
      setState(() {
        _draggingDisplayColIndex = null;
        _dragCanvasX = null;
      });
    }
  }

  int _binarySearchRow(double targetY) {
    if (_rowPositions.isEmpty) {
      return 0;
    }
    if (targetY <= _rowPositions.first) {
      return 0;
    }
    if (targetY >= _rowPositions.last) {
      return _rowPositions.length - 1;
    }

    int low = 0;
    int high = _rowPositions.length - 1;
    while (low <= high) {
      int mid = (low + high) >> 1;
      if (_rowPositions[mid] == targetY) {
        return mid;
      }
      if (_rowPositions[mid] < targetY) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return high.clamp(0, _rowPositions.length - 1);
  }

  int _binarySearchColumn(double targetX) {
    if (_columnPositions.isEmpty) {
      return 0;
    }
    if (targetX <= _columnPositions.first) {
      return 0;
    }
    if (targetX >= _columnPositions.last) {
      return _columnPositions.length - 1;
    }

    int low = 0;
    int high = _columnPositions.length - 1;
    while (low <= high) {
      int mid = (low + high) >> 1;
      if (_columnPositions[mid] == targetX) {
        return mid;
      }
      if (_columnPositions[mid] < targetX) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return high.clamp(0, _columnPositions.length - 1);
  }

  void _copySelectedAreaToClipboard() {
    if (_selectionStart == null || _selectionEnd == null) {
      return;
    }

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();

    final int startDisplayCol = activeColumnOrder.indexOf(
      _selectionStart!.rawColumnIndex,
    );
    final int endDisplayCol = activeColumnOrder.indexOf(
      _selectionEnd!.rawColumnIndex,
    );

    final int minDisplayCol = math.min(startDisplayCol, endDisplayCol);
    final int maxDisplayCol = math.max(startDisplayCol, endDisplayCol);

    final int minRow = math.min(
      _selectionStart!.visibleRowIndex,
      _selectionEnd!.visibleRowIndex,
    );
    final int maxRow = math.max(
      _selectionStart!.visibleRowIndex,
      _selectionEnd!.visibleRowIndex,
    );

    final StringBuffer buffer = StringBuffer();

    for (int r = minRow; r <= maxRow; r++) {
      final List<String> rowLine = [];
      for (int c = minDisplayCol; c <= maxDisplayCol; c++) {
        final rawCol = activeColumnOrder[c];
        final val = rawCol < _visibleCsvData[r].length
            ? _visibleCsvData[r][rawCol]
            : '';
        rowLine.add(val.replaceAll('\n', ' '));
      }
      buffer.writeln(rowLine.join('\t'));
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.get('csv_copied', widget.language)),
        duration: const Duration(seconds: 2),
        backgroundColor: widget.theme.surface,
      ),
    );
  }

  void _clearSelectedArea() {
    if (_selectionStart == null || _selectionEnd == null) {
      return;
    }

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();

    final int startDisplayCol = activeColumnOrder.indexOf(
      _selectionStart!.rawColumnIndex,
    );
    final int endDisplayCol = activeColumnOrder.indexOf(
      _selectionEnd!.rawColumnIndex,
    );

    final int minDisplayCol = math.min(startDisplayCol, endDisplayCol);
    final int maxDisplayCol = math.max(startDisplayCol, endDisplayCol);

    final int minRow = math.min(
      _selectionStart!.visibleRowIndex,
      _selectionEnd!.visibleRowIndex,
    );
    final int maxRow = math.max(
      _selectionStart!.visibleRowIndex,
      _selectionEnd!.visibleRowIndex,
    );

    for (int r = minRow; r <= maxRow; r++) {
      final rawRow = _visibleToRawIndexMap[r];
      for (int c = minDisplayCol; c <= maxDisplayCol; c++) {
        final rawCol = activeColumnOrder[c];
        while (_rawCsvData[rawRow].length <= rawCol) {
          _rawCsvData[rawRow].add('');
        }
        _rawCsvData[rawRow][rawCol] = '';
      }
    }

    _updateVisibleData();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.get('csv_cleared', widget.language)),
        duration: const Duration(seconds: 2),
        backgroundColor: widget.theme.surface,
      ),
    );
  }

  void _toggleSearch(bool show) {
    if (_isLoading) {
      return;
    }

    if (_editingVisibleRowIndex != null) {
      _saveInPlaceCellEdit();
    }

    setState(() {
      _isSearchFieldVisible = show;
    });
    if (show) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchFocusNode.requestFocus();
      });
    } else {
      _searchFocusNode.unfocus();
      _searchTextFieldController.clear();
      _searchController.clear();
    }
  }

  void _showColumnSettingsDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final List<String> headers = _rawCsvData.isNotEmpty
                ? _rawCsvData.first
                : [];

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.get('csv_columnSettings', widget.language),
                        style: TextStyle(
                          color: widget.theme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _columnOrder = List.generate(
                              _totalColumnCount,
                              (i) => i,
                            );
                            _hiddenColumns.clear();
                          });
                          _updateVisibleData();
                        },
                        child: Text(
                          AppStrings.get('csv_showAll', widget.language),
                          style: TextStyle(color: widget.theme.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white10, height: 1),
                Expanded(
                  child: ReorderableListView.builder(
                    itemCount: _columnOrder.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setModalState(() {
                        final item = _columnOrder.removeAt(oldIndex);
                        _columnOrder.insert(newIndex, item);
                      });
                      _updateVisibleData();
                    },
                    itemBuilder: (context, index) {
                      final rawColIdx = _columnOrder[index];
                      final isHidden = _hiddenColumns.contains(rawColIdx);
                      final title =
                          (rawColIdx < headers.length &&
                              headers[rawColIdx].isNotEmpty)
                          ? headers[rawColIdx]
                          : AppStrings.get(
                              'csv_column',
                              widget.language,
                              args: ['${rawColIdx + 1}'],
                            );

                      return ListTile(
                        key: ValueKey('col_$rawColIdx'),
                        leading: Checkbox(
                          value: !isHidden,
                          activeColor: widget.theme.textPrimary,
                          checkColor: widget.theme.bg,
                          onChanged: (val) {
                            setModalState(() {
                              if (val == true) {
                                _hiddenColumns.remove(rawColIdx);
                              } else {
                                if (_hiddenColumns.length <
                                    _columnOrder.length - 1) {
                                  _hiddenColumns.add(rawColIdx);
                                }
                              }
                            });
                            _updateVisibleData();
                          },
                        ),
                        title: Text(
                          title,
                          style: TextStyle(
                            color: isHidden
                                ? widget.theme.textSecondary
                                : widget.theme.textPrimary,
                            decoration: isHidden
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        trailing: Icon(
                          Icons.drag_handle,
                          color: widget.theme.textSecondary,
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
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
      setState(() {
        _isScrolling = true;
      });
    }
  }

  void _onInteractionEnd() {
    _scrollTimer?.cancel();
    _scrollTimer = Timer(const Duration(milliseconds: 300), () {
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
                    child: _selectionStart != null
                        ? _buildSelectionHeaderWidget()
                        : _buildHeaderWidget(),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: widget.theme.textSecondary,
                      ),
                    )
                  : _errorMessage != null
                  ? Center(
                      child: Text(
                        '${AppStrings.get('csv_error', widget.language)}:\n$_errorMessage',
                        style: TextStyle(color: widget.theme.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : _visibleCsvData.isEmpty
                  ? Center(
                      child: Text(
                        AppStrings.get('csv_noData', widget.language),
                        style: TextStyle(color: widget.theme.textSecondary),
                      ),
                    )
                  : _buildInfiniteMatrixTable(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionHeaderWidget() {
    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();
    int count = 0;
    if (_selectionStart != null && _selectionEnd != null) {
      final int startDisplayCol = activeColumnOrder.indexOf(
        _selectionStart!.rawColumnIndex,
      );
      final int endDisplayCol = activeColumnOrder.indexOf(
        _selectionEnd!.rawColumnIndex,
      );
      final int cols = (startDisplayCol - endDisplayCol).abs() + 1;
      final int rows =
          (_selectionStart!.visibleRowIndex - _selectionEnd!.visibleRowIndex)
              .abs() +
          1;
      count = cols * rows;
    }

    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.close, color: widget.theme.textPrimary),
          onPressed: _clearSelection,
        ),
        const SizedBox(width: 8),
        Text(
          AppStrings.get('csv_selected', widget.language, args: ['$count']),
          style: TextStyle(
            color: widget.theme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        IconButton(
          icon: Icon(Icons.copy, color: widget.theme.textSecondary),
          tooltip: AppStrings.get('csv_copy', widget.language),
          onPressed: _copySelectedAreaToClipboard,
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, color: widget.theme.textSecondary),
          tooltip: AppStrings.get('csv_clearCells', widget.language),
          onPressed: _clearSelectedArea,
        ),
      ],
    );
  }

  Widget _buildHeaderWidget() {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _isSearchFieldVisible ? 0.0 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: math.max(
                      10.0,
                      MediaQuery.of(context).size.width - 230,
                    ),
                    child: Text(
                      widget.fileName,
                      style: TextStyle(
                        fontSize: 18,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w400,
                        color: widget.theme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _isLoading
                        ? AppStrings.get('csv_loading', widget.language)
                        : AppStrings.get(
                            'csv_rowsCount',
                            widget.language,
                            args: ['${_visibleCsvData.length}'],
                          ),
                    style: TextStyle(
                      color: widget.theme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 132,
            child: IgnorePointer(
              ignoring: !_isSearchFieldVisible,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _isSearchFieldVisible ? 1.0 : 0.0,
                child: Container(
                  width: math.max(
                    10.0,
                    MediaQuery.of(context).size.width - 230,
                  ),
                  constraints: const BoxConstraints(maxWidth: 200),
                  height: 40,
                  decoration: BoxDecoration(
                    color: widget.theme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: widget.theme.border),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search,
                        size: 18,
                        color: widget.theme.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchTextFieldController,
                          focusNode: _searchFocusNode,
                          style: TextStyle(
                            color: widget.theme.textPrimary,
                            fontSize: 13,
                            fontFamily: 'monospace',
                          ),
                          decoration: InputDecoration(
                            hintText: AppStrings.get(
                              'csv_searchHint',
                              widget.language,
                            ),
                            hintStyle: TextStyle(
                              color: widget.theme.textSecondary,
                              fontSize: 13,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (value) {
                            final activeColumnOrder = _columnOrder
                                .where((c) => !_hiddenColumns.contains(c))
                                .toList();
                            _searchController.performSearch(
                              value,
                              _visibleCsvData,
                              activeColumnOrder,
                            );
                          },
                        ),
                      ),
                      if (_searchController.hasResults) ...[
                        Text(
                          '${_searchController.currentIndex + 1}/${_searchController.results.length}',
                          style: TextStyle(
                            color: widget.theme.textSecondary,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.keyboard_arrow_up,
                            color: widget.theme.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => _searchController.previous(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.keyboard_arrow_down,
                            color: widget.theme.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => _searchController.next(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!_isSearchFieldVisible)
            Positioned(
              right: 132,
              child: IconButton(
                icon: Icon(
                  Icons.search,
                  size: 24,
                  color: widget.theme.textSecondary,
                ),
                onPressed: _isLoading ? null : () => _toggleSearch(true),
              ),
            ),
          Positioned(
            right: 88,
            child: IconButton(
              icon: Icon(
                Icons.save_outlined,
                size: 24,
                color: widget.theme.textSecondary,
              ),
              onPressed: _isLoading ? null : _saveCsvToFile,
              tooltip: AppStrings.get('csv_saveTooltip', widget.language),
            ),
          ),
          Positioned(
            right: 44,
            child: IconButton(
              icon: Icon(
                Icons.view_column_rounded,
                size: 24,
                color: widget.theme.textSecondary,
              ),
              onPressed: _isLoading ? null : _showColumnSettingsDialog,
            ),
          ),
          Positioned(
            right: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) {
                return RotationTransition(
                  turns: animation,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: _isSearchFieldVisible
                  ? IconButton(
                      key: const ValueKey('close_search_mode'),
                      icon: Icon(
                        Icons.clear,
                        size: 24,
                        color: widget.theme.textSecondary,
                      ),
                      onPressed: () => _toggleSearch(false),
                    )
                  : IconButton(
                      key: const ValueKey('close_screen_mode'),
                      icon: Icon(
                        Icons.close,
                        size: 24,
                        color: widget.theme.textPrimary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfiniteMatrixTable() {
    if (_columnPositions.isEmpty || _columnWidths.isEmpty) {
      return const SizedBox();
    }

    final activeColumnOrder = _columnOrder
        .where((c) => !_hiddenColumns.contains(c))
        .toList();
    final double totalWidth = _columnPositions.last + _columnWidths.last;
    final double totalHeight = _rowPositions.last + _rowHeights.last;

    double? activeEditX;
    double? activeEditY;
    double? activeEditW;
    double? activeEditH;
    double leftPadding = 12.0;

    if (_editingVisibleRowIndex != null && _editingRawColumnIndex != null) {
      final int displayIdx = activeColumnOrder.indexOf(_editingRawColumnIndex!);
      if (displayIdx != -1 && _editingVisibleRowIndex! < _rowPositions.length) {
        activeEditX = _columnPositions[displayIdx];
        activeEditY = _rowPositions[_editingVisibleRowIndex!];
        activeEditW = _columnWidths[displayIdx];
        activeEditH = _rowHeights[_editingVisibleRowIndex!];

        final int rawRowIndex = _visibleToRawIndexMap[_editingVisibleRowIndex!];
        if (displayIdx == 0 &&
            _editingRawColumnIndex == 0 &&
            _parentRowIndices.contains(rawRowIndex)) {
          leftPadding = 32.0;
        }
      }
    }

    return ClipRRect(
      key: _tableKey,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        color: widget.theme.surface,
        child: GestureDetector(
          onTapUp: _handleTableTap,
          onLongPressStart: _handleTableLongPress,
          onLongPressMoveUpdate: _handleLongPressMoveUpdate,
          onLongPressEnd: _handleLongPressEnd,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return AnimatedBuilder(
                animation: _transformationController,
                builder: (context, child) {
                  return InteractiveViewer(
                    transformationController: _transformationController,
                    constrained: false,
                    panEnabled: !_isSelectingArea,
                    scaleEnabled: !_isSelectingArea,
                    minScale: 0.15,
                    maxScale: 2.5,
                    boundaryMargin: const EdgeInsets.all(0),
                    onInteractionStart: (_) => _onInteractionStart(),
                    onInteractionUpdate: (_) => _onInteractionUpdate(),
                    onInteractionEnd: (_) => _onInteractionEnd(),
                    child: SizedBox(
                      width: totalWidth,
                      height: totalHeight,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: Size(totalWidth, totalHeight),
                            painter: InfiniteTablePainter(
                              csvData: _visibleCsvData,
                              columnOrder: activeColumnOrder,
                              columnWidths: _columnWidths,
                              columnPositions: _columnPositions,
                              rowHeights: _rowHeights,
                              rowPositions: _rowPositions,
                              matrix: _transformationController.value,
                              textCache: _textPainterCache,
                              viewportWidth: constraints.maxWidth,
                              viewportHeight: constraints.maxHeight,
                              arrayItemHeight: _arrayItemHeight,
                              visibleToRawIndexMap: _visibleToRawIndexMap,
                              parentRowIndices: _parentRowIndices,
                              collapsedRows: _collapsedRows,
                              searchController: _searchController,
                              draggingDisplayColIndex: _draggingDisplayColIndex,
                              dragCanvasX: _dragCanvasX,
                              editingVisibleRowIndex: _editingVisibleRowIndex,
                              editingRawColumnIndex: _editingRawColumnIndex,
                              selectionStart: _selectionStart,
                              selectionEnd: _selectionEnd,
                              theme: widget.theme,
                              language: widget.language,
                            ),
                          ),
                          if (activeEditX != null &&
                              activeEditY != null &&
                              activeEditW != null &&
                              activeEditH != null)
                            Positioned(
                              left: activeEditX,
                              top: activeEditY,
                              width: activeEditW,
                              height: activeEditH,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: widget.theme.surface,
                                  border: Border.all(
                                    color: widget.theme.border,
                                    width: 1.0,
                                  ),
                                ),
                                padding: EdgeInsets.only(
                                  left: leftPadding,
                                  right: 8.0,
                                  top: 4.0,
                                  bottom: 4.0,
                                ),
                                alignment: Alignment.centerLeft,
                                child: TextField(
                                  controller: _cellEditingController,
                                  focusNode: _cellEditingFocusNode,
                                  maxLines: null,
                                  cursorColor: widget.theme.textSecondary,
                                  cursorWidth: 1.5,
                                  style: TextStyle(
                                    color: widget.theme.textPrimary,
                                    fontSize: 13,
                                    fontFamily: 'monospace',
                                  ),
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onSubmitted: (_) => _saveInPlaceCellEdit(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class InfiniteTablePainter extends CustomPainter {
  final List<List<String>> csvData;
  final List<int> columnOrder;
  final List<double> columnWidths;
  final List<double> columnPositions;
  final List<double> rowHeights;
  final List<double> rowPositions;
  final Matrix4 matrix;
  final Map<String, TextPainter> textCache;
  final double viewportWidth;
  final double viewportHeight;
  final double arrayItemHeight;

  final List<int> visibleToRawIndexMap;
  final Set<int> parentRowIndices;
  final Map<int, bool> collapsedRows;
  final CsvSearchController searchController;

  final int? draggingDisplayColIndex;
  final double? dragCanvasX;

  final int? editingVisibleRowIndex;
  final int? editingRawColumnIndex;

  final CellPosition? selectionStart;
  final CellPosition? selectionEnd;

  final AppTheme theme;
  final AppLanguage language;

  InfiniteTablePainter({
    required this.csvData,
    required this.columnOrder,
    required this.columnWidths,
    required this.columnPositions,
    required this.rowHeights,
    required this.rowPositions,
    required this.matrix,
    required this.textCache,
    required this.viewportWidth,
    required this.viewportHeight,
    required this.arrayItemHeight,
    required this.visibleToRawIndexMap,
    required this.parentRowIndices,
    required this.collapsedRows,
    required this.searchController,
    this.draggingDisplayColIndex,
    this.dragCanvasX,
    this.editingVisibleRowIndex,
    this.editingRawColumnIndex,
    this.selectionStart,
    this.selectionEnd,
    required this.theme,
    required this.language,
  });

  TextSpan _buildHighlightedTextSpan(
    String fullText,
    String query,
    bool isFocused,
    TextStyle baseStyle,
  ) {
    if (query.isEmpty || !fullText.toLowerCase().contains(query)) {
      return TextSpan(text: fullText, style: baseStyle);
    }

    final List<TextSpan> spans = [];
    final String lowerFullText = fullText.toLowerCase();
    int start = 0;
    int index = lowerFullText.indexOf(query, start);

    final Color highlightBg = isFocused
        ? theme.textPrimary.withValues(alpha: 0.4)
        : theme.textPrimary.withValues(alpha: 0.15);
    final Color highlightText = isFocused ? theme.bg : theme.textPrimary;

    while (index != -1) {
      if (index > start) {
        spans.add(
          TextSpan(text: fullText.substring(start, index), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: fullText.substring(index, index + query.length),
          style: baseStyle.copyWith(
            backgroundColor: highlightBg,
            color: highlightText,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      start = index + query.length;
      index = lowerFullText.indexOf(query, start);
    }

    if (start < fullText.length) {
      spans.add(TextSpan(text: fullText.substring(start), style: baseStyle));
    }

    return TextSpan(children: spans);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (csvData.isEmpty ||
        rowPositions.isEmpty ||
        columnPositions.isEmpty ||
        columnOrder.isEmpty) {
      return;
    }

    final double scale = matrix.getMaxScaleOnAxis();
    final double visibleLeft = math.max(0.0, -matrix.storage[12] / scale);
    final double visibleTop = math.max(0.0, -matrix.storage[13] / scale);

    final double currentVisibleWidth = viewportWidth / scale;
    final double currentVisibleHeight = viewportHeight / scale;

    int startRow = _binarySearchRow(visibleTop);
    startRow = math.max(0, startRow - 2);

    int endRow = startRow;
    while (endRow < csvData.length - 1 &&
        rowPositions[endRow] < visibleTop + currentVisibleHeight) {
      endRow++;
    }
    endRow = math.min(csvData.length - 1, endRow + 2);

    int startCol = _binarySearchColumn(visibleLeft);
    startCol = math.max(0, startCol - 1);

    int endCol = startCol;
    while (endCol < columnPositions.length - 1 &&
        columnPositions[endCol] < visibleLeft + currentVisibleWidth) {
      endCol++;
    }
    endCol = math.min(columnPositions.length - 1, endCol + 1);

    final paintBorder = Paint()
      ..color = theme.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    final paintHeaderBg = Paint()..color = theme.bg;
    final paintTypeRowBg = Paint()..color = theme.surface;
    final paintBadgeBg = Paint()
      ..color = theme.textPrimary.withValues(alpha: 0.05);
    final paintArrow = Paint()
      ..color = theme.textPrimary
      ..style = PaintingStyle.fill;
    final paintFocusedRowBg = Paint()
      ..color = theme.textPrimary.withValues(alpha: 0.02);
    final paintPlaceholderBg = Paint()
      ..color = theme.textPrimary.withValues(alpha: 0.03);

    final paintSelectionBg = Paint()
      ..color = theme.textPrimary.withValues(alpha: 0.08);

    int minSelectedDisplayCol = -1;
    int maxSelectedDisplayCol = -1;
    int minSelectedRow = -1;
    int maxSelectedRow = -1;

    if (selectionStart != null && selectionEnd != null) {
      final int startDisplayCol = columnOrder.indexOf(
        selectionStart!.rawColumnIndex,
      );
      final int endDisplayCol = columnOrder.indexOf(
        selectionEnd!.rawColumnIndex,
      );

      if (startDisplayCol != -1 && endDisplayCol != -1) {
        minSelectedDisplayCol = math.min(startDisplayCol, endDisplayCol);
        maxSelectedDisplayCol = math.max(startDisplayCol, endDisplayCol);
        minSelectedRow = math.min(
          selectionStart!.visibleRowIndex,
          selectionEnd!.visibleRowIndex,
        );
        maxSelectedRow = math.max(
          selectionStart!.visibleRowIndex,
          selectionEnd!.visibleRowIndex,
        );
      }
    }

    for (int r = startRow; r <= endRow; r++) {
      if (r >= csvData.length) {
        continue;
      }
      final List<String> rowData = csvData[r];
      final double y = rowPositions[r];
      final double currentHeight = rowHeights[r];

      final bool isHeader = r == 0;
      final bool isTypeRow = r == 1;
      final int originalRawIdx = visibleToRawIndexMap[r];

      bool isRowFocused = false;
      if (searchController.hasResults && searchController.currentIndex != -1) {
        if (searchController
                .results[searchController.currentIndex]
                .visibleRowIndex ==
            r) {
          isRowFocused = true;
        }
      }

      for (
        int displayColIdx = startCol;
        displayColIdx <= endCol;
        displayColIdx++
      ) {
        if (displayColIdx >= columnPositions.length) {
          continue;
        }

        final double x = columnPositions[displayColIdx];
        final double currentColumnWidth = columnWidths[displayColIdx];
        final rect = Rect.fromLTWH(x, y, currentColumnWidth, currentHeight);

        if (displayColIdx == draggingDisplayColIndex) {
          canvas.drawRect(rect, paintPlaceholderBg);
          canvas.drawLine(
            Offset(x, y + currentHeight),
            Offset(x + currentColumnWidth, y + currentHeight),
            paintBorder,
          );
          canvas.drawLine(
            Offset(x + currentColumnWidth, y),
            Offset(x + currentColumnWidth, y + currentHeight),
            paintBorder,
          );
          continue;
        }

        final int rawColIdx = columnOrder[displayColIdx];

        if (r == editingVisibleRowIndex && rawColIdx == editingRawColumnIndex) {
          final editBgPaint = Paint()..color = theme.surface;
          canvas.drawRect(rect, editBgPaint);
          canvas.drawLine(
            Offset(x, y + currentHeight),
            Offset(x + currentColumnWidth, y + currentHeight),
            paintBorder,
          );
          canvas.drawLine(
            Offset(x + currentColumnWidth, y),
            Offset(x + currentColumnWidth, y + currentHeight),
            paintBorder,
          );
          continue;
        }

        final bool isSelectedCell =
            !isHeader &&
            !isTypeRow &&
            r >= minSelectedRow &&
            r <= maxSelectedRow &&
            displayColIdx >= minSelectedDisplayCol &&
            displayColIdx <= maxSelectedDisplayCol;

        if (isHeader) {
          canvas.drawRect(rect, paintHeaderBg);
        } else if (isTypeRow) {
          canvas.drawRect(rect, paintTypeRowBg);
        } else if (isSelectedCell) {
          canvas.drawRect(rect, paintSelectionBg);
        } else if (isRowFocused) {
          canvas.drawRect(rect, paintFocusedRowBg);
        }

        canvas.drawLine(
          Offset(x, y + currentHeight),
          Offset(x + currentColumnWidth, y + currentHeight),
          paintBorder,
        );
        canvas.drawLine(
          Offset(x + currentColumnWidth, y),
          Offset(x + currentColumnWidth, y + currentHeight),
          paintBorder,
        );

        if (displayColIdx == 0 &&
            rawColIdx == 0 &&
            !isHeader &&
            !isTypeRow &&
            parentRowIndices.contains(originalRawIdx)) {
          final bool isCollapsed = collapsedRows[originalRawIdx] ?? false;
          final path = Path();

          final double arrowCenterX = x + 16.0;
          final double arrowCenterY = y + (currentHeight / 2);

          if (isCollapsed) {
            path.moveTo(arrowCenterX - 3, arrowCenterY - 5);
            path.lineTo(arrowCenterX + 4, arrowCenterY);
            path.lineTo(arrowCenterX - 3, arrowCenterY + 5);
          } else {
            path.moveTo(arrowCenterX - 5, arrowCenterY - 3);
            path.lineTo(arrowCenterX, arrowCenterY + 4);
            path.lineTo(arrowCenterX + 5, arrowCenterY - 3);
          }
          path.close();
          canvas.drawPath(path, paintArrow);
        }

        final String rawCellText = rawColIdx < rowData.length
            ? rowData[rawColIdx]
            : '';
        if (rawCellText.isEmpty) {
          continue;
        }

        bool isCurrentCellFocused = false;
        if (isRowFocused &&
            searchController
                    .results[searchController.currentIndex]
                    .columnIndex ==
                rawColIdx) {
          isCurrentCellFocused = true;
        }

        if (rawCellText.startsWith('ARRAY:')) {
          final List<String> subItems = rawCellText.substring(6).split('|');

          for (int idx = 0; idx < subItems.length; idx++) {
            final String itemText = subItems[idx];
            final double itemY = y + 8.0 + (idx * arrayItemHeight);

            final badgeRect = RRect.fromRectAndRadius(
              Rect.fromLTWH(
                x + 8.0,
                itemY,
                currentColumnWidth - 16.0,
                arrayItemHeight - 4.0,
              ),
              const Radius.circular(4),
            );
            canvas.drawRRect(badgeRect, paintBadgeBg);

            final String cacheKey =
                "${itemText}_sub_${searchController.currentQuery}_${isCurrentCellFocused}_$idx";
            TextPainter? textPainter = textCache[cacheKey];

            if (textPainter == null) {
              final baseStyle = TextStyle(
                color: theme.textPrimary,
                fontSize: 12,
                fontFamily: 'monospace',
              );
              textPainter = TextPainter(
                text: TextSpan(
                  text: "${idx + 1}. ",
                  style: baseStyle,
                  children: [
                    _buildHighlightedTextSpan(
                      itemText,
                      searchController.currentQuery,
                      isCurrentCellFocused,
                      baseStyle,
                    ),
                  ],
                ),
                textDirection: TextDirection.ltr,
                maxLines: 1,
                ellipsis: '...',
              );
              textPainter.layout();
              textCache[cacheKey] = textPainter;
            }
            textPainter.paint(
              canvas,
              Offset(
                x + 14.0,
                itemY + (arrayItemHeight - 4.0 - textPainter.height) / 2,
              ),
            );
          }
        } else {
          final textXOffset =
              (displayColIdx == 0 &&
                  rawColIdx == 0 &&
                  !isHeader &&
                  !isTypeRow &&
                  parentRowIndices.contains(originalRawIdx))
              ? 32.0
              : 12.0;
          final double maxTextWidth = math.max(
            10.0,
            currentColumnWidth - textXOffset - 12.0,
          );

          final String cacheKey =
              "${rawCellText}_${isHeader}_${isTypeRow}_${searchController.currentQuery}_${isCurrentCellFocused}_$maxTextWidth";
          TextPainter? textPainter = textCache[cacheKey];

          if (textPainter == null) {
            final baseStyle = TextStyle(
              color: isHeader
                  ? theme.textPrimary
                  : isTypeRow
                  ? theme.textSecondary
                  : theme.textPrimary,
              fontWeight: (isHeader || isTypeRow)
                  ? FontWeight.bold
                  : FontWeight.normal,
              fontSize: isTypeRow ? 11 : 13,
              fontFamily: 'monospace',
            );
            textPainter = TextPainter(
              text: _buildHighlightedTextSpan(
                rawCellText,
                searchController.currentQuery,
                isCurrentCellFocused,
                baseStyle,
              ),
              textDirection: TextDirection.ltr,
              maxLines: null,
            );
            textPainter.layout(maxWidth: maxTextWidth);
            textCache[cacheKey] = textPainter;
          }

          final double yOffset = (currentHeight - textPainter.height) / 2;
          textPainter.paint(canvas, Offset(x + textXOffset, y + yOffset));
        }
      }
    }

    if (minSelectedDisplayCol != -1 &&
        maxSelectedDisplayCol != -1 &&
        minSelectedRow != -1 &&
        maxSelectedRow != -1) {
      final double areaLeft = columnPositions[minSelectedDisplayCol];
      final double areaTop = rowPositions[minSelectedRow];
      final double areaRight =
          columnPositions[maxSelectedDisplayCol] +
          columnWidths[maxSelectedDisplayCol];
      final double areaBottom =
          rowPositions[maxSelectedRow] + rowHeights[maxSelectedRow];

      final areaBorderPaint = Paint()
        ..color = theme.textPrimary.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      canvas.drawRect(
        Rect.fromLTRB(areaLeft, areaTop, areaRight, areaBottom),
        areaBorderPaint,
      );
    }

    if (draggingDisplayColIndex != null &&
        dragCanvasX != null &&
        draggingDisplayColIndex! < columnOrder.length) {
      final int rawColIdx = columnOrder[draggingDisplayColIndex!];
      final double currentColumnWidth = columnWidths[draggingDisplayColIndex!];
      final double x = dragCanvasX! - (currentColumnWidth / 2);

      final double startY = rowPositions[startRow];
      final double totalDraggedHeight =
          (rowPositions[endRow] + rowHeights[endRow]) - startY;

      final floatRect = Rect.fromLTWH(
        x,
        startY,
        currentColumnWidth,
        totalDraggedHeight,
      );
      final floatRRect = RRect.fromRectAndRadius(
        floatRect,
        const Radius.circular(8),
      );

      final shadowPath = Path()..addRRect(floatRRect);
      canvas.drawShadow(shadowPath, Colors.black, 8.0, true);

      final paintFloatingBg = Paint()..color = theme.surface;
      canvas.drawRRect(floatRRect, paintFloatingBg);

      final paintFloatingBorder = Paint()
        ..color = theme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRRect(floatRRect, paintFloatingBorder);

      for (int r = startRow; r <= endRow; r++) {
        if (r >= csvData.length) {
          continue;
        }
        final List<String> rowData = csvData[r];
        final double y = rowPositions[r];
        final double currentHeight = rowHeights[r];

        final String rawCellText = rawColIdx < rowData.length
            ? rowData[rawColIdx]
            : '';
        if (rawCellText.isEmpty) {
          continue;
        }

        if (!rawCellText.startsWith('ARRAY:')) {
          final isHeader = r == 0;
          final isTypeRow = r == 1;

          final baseStyle = TextStyle(
            color: isHeader
                ? theme.textPrimary
                : isTypeRow
                ? theme.textSecondary
                : theme.textPrimary,
            fontWeight: (isHeader || isTypeRow)
                ? FontWeight.bold
                : FontWeight.normal,
            fontSize: isTypeRow ? 11 : 13,
            fontFamily: 'monospace',
          );

          final textXOffset =
              (draggingDisplayColIndex == 0 &&
                  rawColIdx == 0 &&
                  !isHeader &&
                  !isTypeRow)
              ? 32.0
              : 12.0;
          final double maxTextWidth = math.max(
            10.0,
            currentColumnWidth - textXOffset - 12.0,
          );

          final textPainter = TextPainter(
            text: TextSpan(text: rawCellText, style: baseStyle),
            textDirection: TextDirection.ltr,
            maxLines: null,
          );
          textPainter.layout(maxWidth: maxTextWidth);
          textPainter.paint(
            canvas,
            Offset(
              x + textXOffset,
              y + (currentHeight - textPainter.height) / 2,
            ),
          );
        }
      }
    }
  }

  int _binarySearchRow(double targetY) {
    if (rowPositions.isEmpty) {
      return 0;
    }
    if (targetY <= rowPositions.first) {
      return 0;
    }
    if (targetY >= rowPositions.last) {
      return rowPositions.length - 1;
    }

    int low = 0;
    int high = rowPositions.length - 1;
    while (low <= high) {
      int mid = (low + high) >> 1;
      if (rowPositions[mid] == targetY) {
        return mid;
      }
      if (rowPositions[mid] < targetY) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return high.clamp(0, rowPositions.length - 1);
  }

  int _binarySearchColumn(double targetX) {
    if (columnPositions.isEmpty) {
      return 0;
    }
    if (targetX <= columnPositions.first) {
      return 0;
    }
    if (targetX >= columnPositions.last) {
      return columnPositions.length - 1;
    }

    int low = 0;
    int high = columnPositions.length - 1;
    while (low <= high) {
      int mid = (low + high) >> 1;
      if (columnPositions[mid] == targetX) {
        return mid;
      }
      if (columnPositions[mid] < targetX) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return high.clamp(0, columnPositions.length - 1);
  }

  @override
  bool shouldRepaint(covariant InfiniteTablePainter oldDelegate) {
    return oldDelegate.matrix != matrix ||
        oldDelegate.csvData != csvData ||
        oldDelegate.columnOrder != columnOrder ||
        oldDelegate.columnWidths != columnWidths ||
        oldDelegate.collapsedRows != collapsedRows ||
        oldDelegate.draggingDisplayColIndex != draggingDisplayColIndex ||
        oldDelegate.dragCanvasX != dragCanvasX ||
        oldDelegate.editingVisibleRowIndex != editingVisibleRowIndex ||
        oldDelegate.editingRawColumnIndex != editingRawColumnIndex ||
        oldDelegate.selectionStart != selectionStart ||
        oldDelegate.selectionEnd != selectionEnd ||
        oldDelegate.searchController.currentIndex !=
            searchController.currentIndex ||
        oldDelegate.searchController.results.length !=
            searchController.results.length;
  }
}

class RowDiffViewWidget extends StatefulWidget {
  final String oldText;
  final String newText;
  final AppTheme theme;

  const RowDiffViewWidget({
    super.key,
    required this.oldText,
    required this.newText,
    required this.theme,
  });

  @override
  State<RowDiffViewWidget> createState() => _RowDiffViewWidgetState();
}

class _RowDiffViewWidgetState extends State<RowDiffViewWidget> {
  final ScrollController _leftScrollController = ScrollController();
  final ScrollController _rightScrollController = ScrollController();
  bool _isSyncingScroll = false;

  @override
  void initState() {
    super.initState();
    _leftScrollController.addListener(() {
      if (_isSyncingScroll) {
        return;
      }
      _isSyncingScroll = true;
      if (_rightScrollController.hasClients) {
        _rightScrollController.jumpTo(_leftScrollController.offset);
      }
      _isSyncingScroll = false;
    });

    _rightScrollController.addListener(() {
      if (_isSyncingScroll) {
        return;
      }
      _isSyncingScroll = true;
      if (_leftScrollController.hasClients) {
        _leftScrollController.jumpTo(_leftScrollController.offset);
      }
      _isSyncingScroll = false;
    });
  }

  @override
  void dispose() {
    _leftScrollController.dispose();
    _rightScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final oldLines = widget.oldText.split('\n');
    final newLines = widget.newText.split('\n');
    final maxLen = math.max(oldLines.length, newLines.length);

    return Row(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _leftScrollController,
            itemCount: maxLen,
            itemBuilder: (context, index) {
              final oldStr = index < oldLines.length ? oldLines[index] : '';
              final newStr = index < newLines.length ? newLines[index] : '';
              final isDifferent = oldStr != newStr;

              return Container(
                color: isDifferent
                    ? const Color(0xff3e1d1d)
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    oldStr,
                    style: TextStyle(
                      color: isDifferent
                          ? const Color(0xffff8a80)
                          : widget.theme.textSecondary,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Container(width: 1, color: widget.theme.border),
        Expanded(
          child: ListView.builder(
            controller: _rightScrollController,
            itemCount: maxLen,
            itemBuilder: (context, index) {
              final oldStr = index < oldLines.length ? oldLines[index] : '';
              final newStr = index < newLines.length ? newLines[index] : '';
              final isDifferent = oldStr != newStr;

              return Container(
                color: isDifferent
                    ? const Color(0xff1b3a20)
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    newStr,
                    style: TextStyle(
                      color: isDifferent
                          ? const Color(0xffb9f6ca)
                          : widget.theme.textSecondary,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
