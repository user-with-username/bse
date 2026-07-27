import 'package:csv/csv.dart';

class CsvRowParser {
  const CsvRowParser._();

  static List<List<String>> parse(String content) {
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
    final List<_ColumnGroup> groups = _groupColumnsByHeader(headers);

    final List<List<String>> optimizedMatrix = [];
    for (final row in stringMatrix) {
      optimizedMatrix.add(_buildOptimizedRow(row, groups));
    }
    return optimizedMatrix;
  }

  static List<_ColumnGroup> _groupColumnsByHeader(List<String> headers) {
    final List<_ColumnGroup> groups = [];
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
        groups.add(
          _ColumnGroup(
            start: startIdx,
            end: endIdx,
            isArray: endIdx > startIdx,
          ),
        );
        i = endIdx + 1;
      } else {
        groups.add(_ColumnGroup(start: i, end: i, isArray: false));
        i++;
      }
    }
    return groups;
  }

  static List<String> _buildOptimizedRow(
    List<String> row,
    List<_ColumnGroup> groups,
  ) {
    final List<String> optimizedRow = [];
    for (final group in groups) {
      if (group.isArray) {
        final List<String> items = [];
        for (int k = group.start; k <= group.end; k++) {
          if (k < row.length) {
            final val = row[k].trim();
            if (val.isNotEmpty) {
              items.add(val);
            }
          }
        }
        optimizedRow.add(items.isEmpty ? '' : 'ARRAY:${items.join("|")}');
      } else {
        optimizedRow.add(group.start < row.length ? row[group.start] : '');
      }
    }
    return optimizedRow;
  }
}

class _ColumnGroup {
  final int start;
  final int end;
  final bool isArray;

  const _ColumnGroup({
    required this.start,
    required this.end,
    required this.isArray,
  });
}
