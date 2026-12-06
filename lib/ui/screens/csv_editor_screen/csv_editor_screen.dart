import 'dart:async';

import 'package:bse/core/constants/strings.dart';
import 'package:bse/core/storage/content_json_manager.dart';
import 'package:bse/core/storage/workspace_fs.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_editor_table.dart';
import 'package:bse/ui/state/csv_autoscroll_controller.dart';
import 'package:bse/ui/state/csv_cell_editor_controller.dart';
import 'package:bse/ui/state/csv_collapse_controller.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_search_controller.dart';
import 'package:bse/ui/state/csv_selection_controller.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_column_settings_sheet.dart';
import 'package:bse/ui/screens/csv_editor_screen/csv_row_diff_sheet.dart';
import 'package:bse/core/editor/base_editor.dart';
import 'package:bse/core/editor/editor_exit_dialog.dart';
import 'package:bse/core/models/cell_position.dart';
import 'package:flutter/material.dart';

import 'csv_editor_data_manager.dart';
import 'csv_editor_cell_editor.dart';
import 'csv_editor_clipboard_manager.dart';
import 'csv_editor_search_manager.dart';
import 'csv_editor_interaction_handler.dart';
import 'csv_editor_header_visibility.dart';
import 'csv_editor_ui_builder.dart';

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

  final CsvColumnController _columns = CsvColumnController();
  final CsvCollapseController _collapse = CsvCollapseController();
  final CsvLayoutController _layout = CsvLayoutController();
  final CsvSelectionController _selection = CsvSelectionController();
  final CsvCellEditorController _cellEditorController =
      CsvCellEditorController();
  final CsvSearchController _searchController = CsvSearchController();
  final CsvAutoScrollController _autoScroll = CsvAutoScrollController();

  final TransformationController _transformationController =
      TransformationController();
  final Map<String, TextPainter> _textPainterCache = {};

  final TextEditingController _searchTextFieldController =
      TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFieldVisible = false;
  DateTime? _lastSystemBackAt;
  bool _allowEditorPop = false;
  bool _closeRequestActive = false;
  bool _isSaving = false;

  CsvDataManager? _dataManager;
  CsvCellEditorManager? _cellEditorManager;
  CsvClipboardManager? _clipboardManager;
  CsvSearchManager? _searchManager;
  CsvInteractionHandler? _interactionHandler;
  CsvHeaderVisibilityManager? _headerVisibilityManager;

  CsvDataManager get _dataManagerInstance {
    _dataManager ??= CsvDataManager(
      filePath: widget.filePath,
      fullPath: widget.fullPath,
      columns: _columns,
      collapse: _collapse,
      layout: _layout,
      contentManager: ContentJsonManager(widget.projectDir, WorkspaceFs()),
      onDataChanged: _onDataChanged,
    );
    return _dataManager!;
  }

  CsvCellEditorManager get _cellEditorManagerInstance {
    _cellEditorManager ??= CsvCellEditorManager(
      controller: _cellEditorController,
      layout: _layout,
      dataManager: _dataManagerInstance,
      onCommit: _onDataChanged,
    );
    return _cellEditorManager!;
  }

  CsvClipboardManager get _clipboardManagerInstance {
    _clipboardManager ??= CsvClipboardManager(
      selection: _selection,
      layout: _layout,
      columns: _columns,
      dataManager: _dataManagerInstance,
    );
    return _clipboardManager!;
  }

  CsvSearchManager get _searchManagerInstance {
    _searchManager ??= CsvSearchManager(
      searchController: _searchController,
      layout: _layout,
      columns: _columns,
      transformationController: _transformationController,
      tableKey: _tableKey,
    );
    return _searchManager!;
  }

  CsvHeaderVisibilityManager get _headerVisibilityManagerInstance {
    _headerVisibilityManager ??= CsvHeaderVisibilityManager(
      onStateChanged: () => setState(() {}),
    );
    return _headerVisibilityManager!;
  }

  CsvInteractionHandler get _interactionHandlerInstance {
    _interactionHandler ??= CsvInteractionHandler(
      layout: _layout,
      selection: _selection,
      autoScroll: _autoScroll,
      columns: _columns,
      collapse: _collapse,
      dataManager: _dataManagerInstance,
      cellEditor: _cellEditorManagerInstance,
      transformationController: _transformationController,
      tableKey: _tableKey,
      showCellContextMenu: _showCellContextMenu,
      showColumnHeaderMenu: _showColumnHeaderMenu,
      openRowDiffDialog: _openRowDiffDialog,
    );
    return _interactionHandler!;
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _cellEditorController.focusNode.addListener(() {
      if (!_cellEditorController.focusNode.hasFocus) {
        _cellEditorManagerInstance.commitEditing();
        setState(() {});
      }
    });
  }

  void _onDataChanged() {
    _textPainterCache.clear();
    setState(() {});
    if (_searchTextFieldController.text.isNotEmpty) {
      _searchManagerInstance.performSearch(
        _searchTextFieldController.text,
        _layout.visibleData,
      );
    }
  }

  void _onSearchChanged() {
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_searchController.hasResults &&
          _searchController.currentIndex != -1) {
        _searchManagerInstance.scrollToCurrentResult();
      }
    });
  }

  @override
  void dispose() {
    _autoScroll.dispose();
    _transformationController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchTextFieldController.dispose();
    _searchFocusNode.dispose();
    _cellEditorController.dispose();
    _textPainterCache.clear();
    _headerVisibilityManager?.dispose();
    super.dispose();
  }

  @override
  Future<void> open() async {
    try {
      await _dataManagerInstance.open();
      if (mounted) setState(() => isLoading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      }
    }
  }

  @override
  void edit(EditIntent intent) {
    final target = intent.target;
    if (target is! CellPosition) return;
    _dataManagerInstance.edit(
      target.visibleRowIndex,
      target.rawColumnIndex,
      intent.value as String? ?? '',
    );
  }

  @override
  Future<void> save() async {
    if (_isSaving) return;
    _commitCellEditing();
    if (_dataManagerInstance.rawCsvData.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      await _dataManagerInstance.save();
    } catch (error) {
      if (mounted) {
        showEditorSnackBar(
          '${_getString('csv_saveError', 'Не удалось сохранить изменения')}: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _commitCellEditing() {
    if (!_cellEditorManagerInstance.isEditing) return;
    _cellEditorManagerInstance.commitEditing();
    if (mounted) setState(() {});
  }

  bool get _hasUnsavedChanges =>
      _dataManager != null && _dataManagerInstance.hasUnsavedChanges;

  Future<void> _handleSystemBack() async {
    if (!mounted || _allowEditorPop || _closeRequestActive) return;
    if (_isSaving) {
      showEditorSnackBar(tr('editor_saving'));
      return;
    }
    final now = DateTime.now();
    final previous = _lastSystemBackAt;
    if (previous == null ||
        now.difference(previous) > const Duration(seconds: 2)) {
      _lastSystemBackAt = now;
      showEditorSnackBar(tr('editor_backAgainToClose'));
      return;
    }
    _lastSystemBackAt = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await _requestEditorClose();
  }

  Future<void> _requestEditorClose() async {
    if (!mounted || _allowEditorPop || _closeRequestActive) return;
    if (_isSaving) {
      showEditorSnackBar(tr('editor_saving'));
      return;
    }
    _lastSystemBackAt = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _closeRequestActive = true;
    try {
      _commitCellEditing();
      if (!_hasUnsavedChanges) {
        _popEditorRoute();
        return;
      }
      final choice = await showEditorExitDialog(
        context: context,
        theme: widget.theme,
        language: widget.language,
      );
      if (!mounted || choice == EditorExitChoice.cancel) return;
      if (choice == EditorExitChoice.save) {
        await save();
        if (!mounted || _hasUnsavedChanges) return;
      }
      _popEditorRoute();
    } finally {
      _closeRequestActive = false;
    }
  }

  void _popEditorRoute() {
    if (!mounted || _allowEditorPop) return;
    setState(() => _allowEditorPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  String _getString(String key, String defaultValue) {
    try {
      return AppStrings.get(key, widget.language);
    } catch (e) {
      return defaultValue;
    }
  }

  void _toggleSearch(bool show) {
    if (isLoading) return;
    if (_cellEditorManagerInstance.isEditing) {
      _cellEditorManagerInstance.commitEditing();
      setState(() {});
    }
    setState(() => _isSearchFieldVisible = show);
    if (show) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _searchFocusNode.requestFocus(),
      );
    } else {
      _searchFocusNode.unfocus();
      _searchTextFieldController.clear();
      _searchController.clear();
    }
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
            _interactionHandlerInstance.resetLongPress();
            _clipboardManagerInstance.copySelectedAreaToClipboard().then((_) {
              showEditorSnackBar(_getString('csv_copied', 'Copied'));
            });
          },
          child: Row(
            children: [
              Icon(Icons.copy, color: widget.theme.textSecondary, size: 18),
              const SizedBox(width: 8),
              Text(
                _getString('csv_copy', 'Copy'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: () {
            _interactionHandlerInstance.resetLongPress();
            _clipboardManagerInstance.pasteFromClipboard().then((_) {
              showEditorSnackBar(_getString('csv_pasted', 'Pasted'));
            });
          },
          child: Row(
            children: [
              Icon(Icons.paste, color: widget.theme.textSecondary, size: 18),
              const SizedBox(width: 8),
              Text(
                _getString('csv_paste', 'Paste'),
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: () {
            _interactionHandlerInstance.resetLongPress();
            _clipboardManagerInstance.clearSelectedArea();
            showEditorSnackBar(_getString('csv_cleared', 'Cleared'));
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
                style: TextStyle(color: widget.theme.textPrimary, fontSize: 13),
              ),
            ],
          ),
        ),
        if (isSingleCell)
          PopupMenuItem(
            onTap: () {
              _interactionHandlerInstance.resetLongPress();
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
      _interactionHandlerInstance.resetLongPress();
    });
  }

  void _showColumnHeaderMenu(
    Offset globalPosition,
    int rawColIdx,
    int clickedRowIdx,
  ) {
    final List<String> headers = _dataManagerInstance.rawCsvData.isNotEmpty
        ? List<String>.from(_dataManagerInstance.rawCsvData.first)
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
            _dataManagerInstance.updateVisibleData();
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

  void _openRowDiffDialog(int clickedRowIndex) {
    final headers = _dataManagerInstance.rawCsvData.isNotEmpty
        ? List<String>.from(_dataManagerInstance.rawCsvData.first)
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

  void _handleTableTap(TapUpDetails details) {
    _interactionHandlerInstance.onTableTap(details);
    setState(() {});
    if (_cellEditorManagerInstance.isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _cellEditorManagerInstance.focusNode.requestFocus();
      });
    }
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    _interactionHandlerInstance.onLongPressStart(details);
    setState(() {});
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    _interactionHandlerInstance.onLongPressMoveUpdate(details);
    setState(() {});
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    _interactionHandlerInstance.onLongPressEnd(details);
    setState(() {});
  }

  void _onInteractionStart() {
    _headerVisibilityManagerInstance.onInteractionStart();
  }

  void _onInteractionUpdate() {
    _headerVisibilityManagerInstance.onInteractionUpdate();
  }

  void _onInteractionEnd() {
    _headerVisibilityManagerInstance.onInteractionEnd();
  }

  @override
  Widget build(BuildContext context) {
    CsvActiveEdit? activeEdit;
    if (_cellEditorManagerInstance.isEditing) {
      final visibleRow = _cellEditorManagerInstance.editingVisibleRowIndex!;
      final rawCol = _cellEditorManagerInstance.editingRawColumnIndex!;
      final displayIdx = _columns.activeColumnOrder.indexOf(rawCol);
      if (displayIdx != -1 && visibleRow < _layout.rowPositions.length) {
        final int rawRowIndex = _layout.visibleToRawIndexMap[visibleRow];
        double leftPadding = 12.0;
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

    return PopScope(
      canPop: _allowEditorPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_handleSystemBack());
      },
      child: Scaffold(
        backgroundColor: widget.theme.bg,
        body: SafeArea(
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.fastOutSlowIn,
                height: _headerVisibilityManagerInstance.isHeaderVisible
                    ? 64.0
                    : 0.0,
                child: ClipRect(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _headerVisibilityManagerInstance.isHeaderVisible
                        ? 1.0
                        : 0.0,
                    child: Container(
                      height: 64.0,
                      color: widget.theme.bg,
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      alignment: Alignment.center,
                      child: CsvEditorUIBuilder.buildTopBar(
                        fileName: widget.fileName,
                        isLoading: isLoading,
                        visibleRowCount: _layout.visibleData.length,
                        selectedCellCount:
                            _selection.hasSelection &&
                                _selection.start != null &&
                                _selection.end != null
                            ? _selection.selectedCellCount(
                                _columns.activeColumnOrder,
                              )
                            : 0,
                        isSearchFieldVisible: _isSearchFieldVisible,
                        searchTextController: _searchTextFieldController,
                        searchFocusNode: _searchFocusNode,
                        searchController: _searchController,
                        theme: widget.theme,
                        language: widget.language,
                        onSearchChanged: (value) {
                          _searchManagerInstance.performSearch(
                            value,
                            _layout.visibleData,
                          );
                        },
                        onToggleSearch: _toggleSearch,
                        onSave: save,
                        onShowColumnSettings: () {
                          final List<String> headers =
                              _dataManagerInstance.rawCsvData.isNotEmpty
                              ? List<String>.from(
                                  _dataManagerInstance.rawCsvData.first,
                                )
                              : <String>[];
                          showCsvColumnSettingsSheet(
                            context: context,
                            columns: _columns,
                            headers: headers,
                            theme: widget.theme,
                            language: widget.language,
                            onChanged: _dataManagerInstance.updateVisibleData,
                          );
                        },
                        onClose: _requestEditorClose,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: CsvEditorUIBuilder.buildBody(
                  isLoading: isLoading,
                  errorMessage: errorMessage,
                  visibleData: _layout.visibleData,
                  layout: _layout,
                  columns: _columns,
                  collapse: _collapse,
                  selection: _selection,
                  cellEditor: _cellEditorManagerInstance,
                  searchController: _searchController,
                  searchManager: _searchManagerInstance,
                  transformationController: _transformationController,
                  tableKey: _tableKey,
                  textPainterCache: _textPainterCache,
                  theme: widget.theme,
                  language: widget.language,
                  onTapUp: _handleTableTap,
                  onLongPressStart: _handleLongPressStart,
                  onLongPressMoveUpdate: _handleLongPressMoveUpdate,
                  onLongPressEnd: _handleLongPressEnd,
                  onInteractionStart: _onInteractionStart,
                  onInteractionUpdate: _onInteractionUpdate,
                  onInteractionEnd: _onInteractionEnd,
                  activeEdit: activeEdit,
                  cellEditTextController:
                      _cellEditorManagerInstance.textController,
                  cellEditFocusNode: _cellEditorManagerInstance.focusNode,
                  onCellEditSubmitted: _cellEditorManagerInstance.commitEditing,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
