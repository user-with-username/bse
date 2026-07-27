class CsvColumnController {
  int totalColumnCount = 0;
  List<int> columnOrder = [];
  final Set<int> hiddenColumns = {};

  int? draggingDisplayColIndex;
  double? dragCanvasX;

  bool get isDragging => draggingDisplayColIndex != null;

  void ensureInitialized(int columnCount) {
    if (columnOrder.isNotEmpty) return;
    totalColumnCount = columnCount;
    columnOrder = List.generate(columnCount, (i) => i);
  }

  List<int> get activeColumnOrder =>
      columnOrder.where((c) => !hiddenColumns.contains(c)).toList();

  void hide(int rawColIdx) {
    if (activeColumnOrder.length > 1) {
      hiddenColumns.add(rawColIdx);
    }
  }

  void toggleVisibility(int rawColIdx, bool visible) {
    if (visible) {
      hiddenColumns.remove(rawColIdx);
    } else if (hiddenColumns.length < columnOrder.length - 1) {
      hiddenColumns.add(rawColIdx);
    }
  }

  void showAll() {
    columnOrder = List.generate(totalColumnCount, (i) => i);
    hiddenColumns.clear();
  }

  void reorder(int oldIndex, int newIndex) {
    final item = columnOrder.removeAt(oldIndex);
    columnOrder.insert(newIndex, item);
  }

  void beginDrag(int displayColIdx, double canvasX) {
    draggingDisplayColIndex = displayColIdx;
    dragCanvasX = canvasX;
  }

  void updateDragX(double canvasX) {
    dragCanvasX = canvasX;
  }

  bool maybeSwapWithNeighbour({
    required List<double> columnPositions,
    required List<double> columnWidths,
    required double currentCanvasX,
  }) {
    if (draggingDisplayColIndex == null) return false;
    final activeOrder = activeColumnOrder;
    final int currentDisplayIdx = draggingDisplayColIndex!;

    if (currentDisplayIdx > 0) {
      final double prevColBoundary =
          columnPositions[currentDisplayIdx - 1] +
          (columnWidths[currentDisplayIdx - 1] * 0.35);
      if (currentCanvasX < prevColBoundary) {
        _swapDisplayIndices(
          activeOrder,
          currentDisplayIdx,
          currentDisplayIdx - 1,
        );
        draggingDisplayColIndex = currentDisplayIdx - 1;
        return true;
      }
    }

    if (currentDisplayIdx < activeOrder.length - 1) {
      final double nextColBoundary =
          columnPositions[currentDisplayIdx + 1] +
          (columnWidths[currentDisplayIdx + 1] * 0.65);
      if (currentCanvasX > nextColBoundary) {
        _swapDisplayIndices(
          activeOrder,
          currentDisplayIdx,
          currentDisplayIdx + 1,
        );
        draggingDisplayColIndex = currentDisplayIdx + 1;
        return true;
      }
    }
    return false;
  }

  void _swapDisplayIndices(List<int> activeOrder, int a, int b) {
    final rawA = activeOrder[a];
    final rawB = activeOrder[b];
    final idxA = columnOrder.indexOf(rawA);
    final idxB = columnOrder.indexOf(rawB);
    columnOrder[idxA] = rawB;
    columnOrder[idxB] = rawA;
  }

  void endDrag() {
    draggingDisplayColIndex = null;
    dragCanvasX = null;
  }
}
