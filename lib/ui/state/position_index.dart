class PositionIndex {
  const PositionIndex._();

  static int locate(List<double> positions, double target) {
    if (positions.isEmpty) {
      return 0;
    }
    if (target <= positions.first) {
      return 0;
    }
    if (target >= positions.last) {
      return positions.length - 1;
    }

    int low = 0;
    int high = positions.length - 1;
    while (low <= high) {
      final int mid = (low + high) >> 1;
      if (positions[mid] == target) {
        return mid;
      }
      if (positions[mid] < target) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return high.clamp(0, positions.length - 1);
  }
}
