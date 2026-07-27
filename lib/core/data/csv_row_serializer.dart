class CsvRowSerializer {
  const CsvRowSerializer._();

  static String toCsvString(List<List<String>> data) {
    if (data.isEmpty) {
      return '';
    }

    final int maxCols = _maxColumnCount(data);
    final List<List<String>> expandedMatrix = _expandArrayCells(data, maxCols);
    return _joinAsCsv(expandedMatrix);
  }

  static int _maxColumnCount(List<List<String>> data) {
    int maxCols = 0;
    for (final row in data) {
      if (row.length > maxCols) {
        maxCols = row.length;
      }
    }
    return maxCols;
  }

  static List<List<String>> _expandArrayCells(
    List<List<String>> data,
    int maxCols,
  ) {
    final List<List<String>> expandedMatrix = [];
    for (final row in data) {
      final List<String> expandedRow = [];
      for (int c = 0; c < maxCols; c++) {
        final cell = c < row.length ? row[c] : '';
        if (cell.startsWith('ARRAY:')) {
          expandedRow.addAll(cell.substring(6).split('|'));
        } else {
          expandedRow.add(cell);
        }
      }
      expandedMatrix.add(expandedRow);
    }
    return expandedMatrix;
  }

  static String _joinAsCsv(List<List<String>> matrix) {
    final StringBuffer sb = StringBuffer();
    for (int r = 0; r < matrix.length; r++) {
      final List<String> quotedFields = matrix[r]
          .map((cell) => '"${cell.replaceAll('"', '""')}"')
          .toList();
      sb.write(quotedFields.join(','));
      if (r < matrix.length - 1) {
        sb.write('\n');
      }
    }
    return sb.toString();
  }
}
