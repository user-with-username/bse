import 'dart:io';

import 'package:bse/core/data/csv_row_parser.dart';
import 'package:bse/core/models/csv_delta.dart';
import 'package:bse/core/storage/content_json_manager.dart';
import 'package:bse/ui/state/csv_layout_controller.dart';
import 'package:bse/ui/state/csv_column_controller.dart';
import 'package:bse/ui/state/csv_collapse_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class CsvDataManager {
  final String filePath;
  final String fullPath;
  final CsvColumnController columns;
  final CsvCollapseController collapse;
  final CsvLayoutController layout;
  final ContentJsonManager contentManager;
  final VoidCallback onDataChanged;

  List<List<String>> rawCsvData = [];
  List<List<String>> originalCsvData = [];
  List<List<String>> savedCsvData = [];
  CsvDelta existingDelta = CsvDelta();
  final Map<int, String> rowNameMap = {};
  final Map<int, String> colNameMap = {};
  List<String> columnTypes = [];

  bool get hasUnsavedChanges {
    if (rawCsvData.length != savedCsvData.length) return true;
    for (var rowIndex = 0; rowIndex < rawCsvData.length; rowIndex++) {
      final currentRow = rawCsvData[rowIndex];
      final originalRow = savedCsvData[rowIndex];
      if (currentRow.length != originalRow.length) return true;
      for (
        var columnIndex = 0;
        columnIndex < currentRow.length;
        columnIndex++
      ) {
        if (currentRow[columnIndex] != originalRow[columnIndex]) return true;
      }
    }
    return false;
  }

  CsvDataManager({
    required this.filePath,
    required this.fullPath,
    required this.columns,
    required this.collapse,
    required this.layout,
    required this.contentManager,
    required this.onDataChanged,
  });

  Future<void> open() async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw 'no file: $filePath';
      }

      final rawContent = await file.readAsString();

      try {
        final rawResult = await compute(CsvRowParser.parse, rawContent);
        final List<List<String>> parsed = (rawResult as List)
            .map((row) => (row as List).map((cell) => cell.toString()).toList())
            .toList();

        if (parsed.isNotEmpty && parsed[0].isNotEmpty) {
          rawCsvData = parsed;
          originalCsvData = parsed
              .map((row) => List<String>.from(row))
              .toList();

          _buildMappingFromCsv();
        }
      } catch (e) {
        throw Exception('Failed to parse: $e');
      }

      await _loadAndApplyDelta();
      savedCsvData = rawCsvData.map((row) => List<String>.from(row)).toList();

      collapse.recomputeParents(rawCsvData);
      _updateVisibleData();
    } catch (e) {
      rethrow;
    }
  }

  void _buildMappingFromCsv() {
    if (rawCsvData.isEmpty) return;

    rowNameMap.clear();
    colNameMap.clear();

    final headers = rawCsvData[0];
    for (int i = 0; i < headers.length; i++) {
      if (headers[i].isNotEmpty) {
        colNameMap[i] = headers[i];
      }
    }

    final hasTypeRow = rawCsvData.length > 1 && _isTypeRow(rawCsvData[1]);
    final firstDataRow = hasTypeRow ? 2 : 1;
    columnTypes = hasTypeRow ? List<String>.from(rawCsvData[1]) : [];

    String? currentRowName;
    for (int i = firstDataRow; i < rawCsvData.length; i++) {
      final row = rawCsvData[i];
      if (row.isNotEmpty && row[0].isNotEmpty) {
        currentRowName = row[0];
      }
      if (currentRowName != null) {
        rowNameMap[i] = currentRowName;
      }
    }
  }

  bool _isTypeRow(List<String> row) {
    if (row.isEmpty) return false;
    final type = _normalizedType(row.first);
    return const {
      'string',
      'int',
      'boolean',
      'bool',
      'stringarray',
      'intarray',
      'booleanarray',
      'boolarray',
    }.contains(type);
  }

  String _normalizedType(String value) {
    var normalized = value.trim();
    if (normalized.startsWith('ARRAY:')) {
      normalized = normalized.substring(6).split('|').first;
    }
    return normalized.trim().toLowerCase();
  }

  Future<void> _loadAndApplyDelta() async {
    final tableName = p.basenameWithoutExtension(fullPath);
    existingDelta = await contentManager.loadDelta(tableName);

    final headers = rawCsvData.isNotEmpty
        ? List<String>.from(rawCsvData.first)
        : [];
    existingDelta.applyToData(
      rawCsvData,
      headers.map((h) => h.toString()).toList(),
      rowNameMap,
    );
  }

  void edit(int visibleRow, int rawColumn, String newValue) {
    final int rawRow = layout.visibleToRawIndexMap[visibleRow];
    while (rawCsvData[rawRow].length <= rawColumn) {
      rawCsvData[rawRow].add('');
    }
    rawCsvData[rawRow][rawColumn] = newValue;
    _updateVisibleData();
  }

  Future<void> save() async {
    if (rawCsvData.isEmpty || originalCsvData.isEmpty) return;

    final tableName = p.basenameWithoutExtension(fullPath);
    final saveSnapshot = rawCsvData
        .map((row) => List<String>.from(row))
        .toList();
    existingDelta = await contentManager.computeAndSaveDelta(
      tableName,
      saveSnapshot,
      originalCsvData,
      List<String>.from(originalCsvData.first),
      rowNameMap,
      columnTypes,
    );
    savedCsvData = saveSnapshot;
  }

  void _updateVisibleData() {
    if (rawCsvData.isEmpty) return;
    layout.recompute(rawData: rawCsvData, columns: columns, collapse: collapse);
    onDataChanged();
  }

  void updateRawData(List<List<String>> newData) {
    rawCsvData = newData;
    _updateVisibleData();
  }

  void updateVisibleData() {
    _updateVisibleData();
  }
}
