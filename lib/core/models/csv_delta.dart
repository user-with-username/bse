class CsvDelta {
  final Map<String, Map<String, dynamic>> _changes;

  CsvDelta() : _changes = {};

  CsvDelta.fromJson(Map<String, dynamic> json) : _changes = {} {
    json.forEach((rowKey, rowData) {
      if (rowData is! Map) return;
      _changes[rowKey] = Map<String, dynamic>.from(rowData);
    });
  }

  CsvDelta._internal(this._changes);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> result = {};
    _changes.forEach((row, cols) {
      result[row] = Map<String, dynamic>.from(cols);
    });
    return result;
  }

  void applyToData(
    List<List<String>> data,
    List<String> headers,
    Map<int, String> rowNameMap,
  ) {
    final rowIndexes = <String, List<int>>{};
    rowNameMap.forEach((index, name) {
      rowIndexes.putIfAbsent(name, () => []).add(index);
    });

    _changes.forEach((rowName, cols) {
      final indexes = rowIndexes[rowName];
      if (indexes == null || indexes.isEmpty) return;

      cols.forEach((colName, value) {
        final colIndex = headers.indexOf(colName);
        if (colIndex < 0) return;

        if (value is List && indexes.length > 1) {
          for (int i = 0; i < indexes.length; i++) {
            final rowIndex = indexes[i];
            if (rowIndex < 0 || rowIndex >= data.length) continue;
            while (data[rowIndex].length <= colIndex) {
              data[rowIndex].add('');
            }
            data[rowIndex][colIndex] =
                i < value.length ? _toCellString(value[i]) : '';
          }
          return;
        }

        final rowIndex = indexes.first;
        if (rowIndex < 0 || rowIndex >= data.length) return;
        while (data[rowIndex].length <= colIndex) {
          data[rowIndex].add('');
        }
        data[rowIndex][colIndex] = _toCellString(value);
      });
    });
  }

  bool get isEmpty => _changes.isEmpty;

  CsvDelta merge(CsvDelta other) {
    final Map<String, Map<String, dynamic>> merged = {};

    for (final rowEntry in _changes.entries) {
      merged[rowEntry.key] = Map<String, dynamic>.from(rowEntry.value);
    }

    for (final rowEntry in other._changes.entries) {
      merged.putIfAbsent(rowEntry.key, () => {});
      merged[rowEntry.key]!.addAll(rowEntry.value);
    }

    return CsvDelta._internal(merged);
  }

  static CsvDelta fromDataDifference(
    List<List<String>> currentData,
    List<List<String>> originalData,
    List<String> headers,
    Map<int, String> rowNameMap,
    List<String> columnTypes,
  ) {
    final delta = CsvDelta();
    final rowsByName = <String, List<int>>{};
    rowNameMap.forEach((index, rowName) {
      if (index >= 0 && index < currentData.length) {
        rowsByName.putIfAbsent(rowName, () => []).add(index);
      }
    });

    rowsByName.forEach((rowName, rowIndexes) {
      for (int col = 0; col < headers.length; col++) {
        final colName = headers[col];
        if (colName.isEmpty) continue;

        final currentValues = rowIndexes.map((row) {
          return col < currentData[row].length ? currentData[row][col] : '';
        }).toList();
        final originalValues = rowIndexes.map((row) {
          return row < originalData.length && col < originalData[row].length
              ? originalData[row][col]
              : '';
        }).toList();

        final changed = List.generate(
          currentValues.length,
          (index) => currentValues[index] != originalValues[index],
        ).any((value) => value);
        if (!changed) continue;

        final type = col < columnTypes.length ? columnTypes[col] : '';
        final dynamic jsonValue;
        if (rowIndexes.length > 1) {
          jsonValue = currentValues
              .map((value) => _toJsonArrayElement(value, type))
              .toList();
        } else {
          jsonValue = _toJsonValue(currentValues.first, type);
        }

        delta._changes.putIfAbsent(rowName, () => {})[colName] = jsonValue;
      }
    });

    return delta;
  }

  static dynamic _toJsonArrayElement(String value, String type) {
    if (value.isEmpty) return null;
    if (value.startsWith('ARRAY:')) return _toJsonValue(value, type);
    return _parseScalar(value, _scalarType(type));
  }

  static dynamic _toJsonValue(String value, String type) {
    if (value.isEmpty) return null;

    if (value.startsWith('ARRAY:')) {
      final scalarType = _scalarType(type);
      return value
          .substring(6)
          .split('|')
          .where((item) => item.isNotEmpty)
          .map((item) => _parseScalar(item, scalarType))
          .toList();
    }

    final normalizedType = _typeName(type);
    if (normalizedType.endsWith('array')) {
      final scalarType = normalizedType.substring(
        0,
        normalizedType.length - 5,
      );
      return [_parseScalar(value, scalarType)];
    }

    return _parseScalar(value, normalizedType);
  }

  static dynamic _parseScalar(String value, String type) {
    switch (type) {
      case 'int':
        return int.tryParse(value.trim()) ?? value;
      case 'boolean':
      case 'bool':
        final normalized = value.trim().toLowerCase();
        if (normalized == 'true' || normalized == '1') return true;
        if (normalized == 'false' || normalized == '0') return false;
        return value;
      default:
        return value;
    }
  }

  static String _scalarType(String type) {
    final normalized = _typeName(type);
    if (normalized.endsWith('array')) {
      return normalized.substring(0, normalized.length - 5);
    }
    return normalized;
  }

  static String _typeName(String type) {
    var normalized = type.trim();
    if (normalized.startsWith('ARRAY:')) {
      normalized = normalized.substring(6).split('|').first;
    }
    return normalized.trim().toLowerCase();
  }

  static String _toCellString(dynamic value) {
    if (value == null) return '';
    if (value is List) {
      final items = value.where((item) => item != null).map((item) {
        return item.toString();
      }).toList();
      return items.isEmpty ? '' : 'ARRAY:${items.join('|')}';
    }
    return value.toString();
  }

  bool hasChange(String row, String col) {
    return _changes.containsKey(row) && _changes[row]!.containsKey(col);
  }

  dynamic getChange(String row, String col) {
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
