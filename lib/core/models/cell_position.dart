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
