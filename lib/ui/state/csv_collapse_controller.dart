class CsvCollapseController {
  final Map<int, bool> collapsedRows = {};
  final Set<int> parentRowIndices = {};

  void recomputeParents(List<List<String>> rawData) {
    parentRowIndices.clear();
    int lastParentIdx = -1;
    for (int r = 2; r < rawData.length; r++) {
      final row = rawData[r];
      if (row.isNotEmpty && row[0].trim().isNotEmpty) {
        lastParentIdx = r;
      } else if (lastParentIdx != -1) {
        parentRowIndices.add(lastParentIdx);
      }
    }
  }

  bool isCollapsed(int rawRowIndex) => collapsedRows[rawRowIndex] ?? false;

  bool isParent(int rawRowIndex) => parentRowIndices.contains(rawRowIndex);

  void toggle(int rawRowIndex) {
    collapsedRows[rawRowIndex] = !isCollapsed(rawRowIndex);
  }
}
