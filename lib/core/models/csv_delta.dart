class CsvDelta {
  final Map<String, Map<String, String>> _changes;

  CsvDelta() : _changes = {};

  CsvDelta.fromJson(Map<String, dynamic> json) : _changes = {} {
    json.forEach((rowKey, rowData) {
      _changes[rowKey] = {};
      (rowData as Map<String, dynamic>).forEach((colKey, value) {
        _changes[rowKey]![colKey] = value.toString();
      });
    });
  }

  CsvDelta._internal(this._changes);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> result = {};
    _changes.forEach((row, cols) {
      final Map<String, String> colMap = {};
      cols.forEach((col, value) {
        colMap[col] = value;
      });
      result[row] = colMap;
    });
    return result;
  }

  void applyToData(
    List<List<String>> data,
    List<String> headers,
    Map<int, String> rowNameMap,
  ) {
    _changes.forEach((rowName, cols) {
      int? rowIndex;
      for (int i = 0; i < data.length; i++) {
        if (i == 0) continue;
        final String? rowKey = rowNameMap[i - 1];
        if (rowKey == rowName) {
          rowIndex = i;
          break;
        }
      }
      if (rowIndex == null) return;
      final int r = rowIndex;

      cols.forEach((colName, value) {
        int? colIndex;
        for (int c = 0; c < headers.length; c++) {
          if (headers[c] == colName) {
            colIndex = c;
            break;
          }
        }
        if (colIndex == null) return;
        final int c = colIndex;

        while (data[r].length <= c) {
          data[r].add('');
        }
        data[r][c] = value;
      });
    });
  }

  bool get isEmpty => _changes.isEmpty;

  CsvDelta merge(CsvDelta other) {
    final Map<String, Map<String, String>> merged = {};

    for (var rowEntry in _changes.entries) {
      final row = rowEntry.key;
      merged[row] = Map<String, String>.from(rowEntry.value);
    }

    for (var rowEntry in other._changes.entries) {
      final row = rowEntry.key;
      if (!merged.containsKey(row)) {
        merged[row] = {};
      }
      merged[row]!.addAll(rowEntry.value);
    }

    return CsvDelta._internal(merged);
  }

  static CsvDelta fromDataDifference(
    List<List<String>> currentData,
    List<List<String>> originalData,
    List<String> headers,
    Map<int, String> rowNameMap,
  ) {
    final delta = CsvDelta();
    final int rowCount = currentData.length;

    for (int row = 0; row < rowCount; row++) {
      if (row == 0) continue;

      final String? rowName = rowNameMap[row - 1];
      if (rowName == null || rowName.isEmpty) continue;

      final int colCount = currentData[row].length;
      for (int col = 0; col < colCount; col++) {
        if (col >= headers.length) continue;

        final String colName = headers[col];
        if (colName.isEmpty) continue;

        final String currentValue = currentData[row][col];
        final String originalValue =
            (row < originalData.length && col < originalData[row].length)
            ? originalData[row][col]
            : '';

        if (currentValue != originalValue) {
          delta._changes
              .putIfAbsent(rowName, () => {})[colName] = currentValue;
        }
      }
    }

    return delta;
  }

  bool hasChange(String row, String col) {
    return _changes.containsKey(row) && _changes[row]!.containsKey(col);
  }

  String? getChange(String row, String col) {
    if (hasChange(row, col)) {
      return _changes[row]![col];
    }
    return null;
  }

  Set<String> get changedRows => Set<String>.from(_changes.keys);

  Set<String> getChangedColumns(String row) {
    return _changes.containsKey(row)
        ? Set<String>.from(_changes[row]!.keys)
        : <String>{};
  }

  @override
  String toString() {
    return 'CsvDelta(changes: $_changes)';
  }
}