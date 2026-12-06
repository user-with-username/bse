import 'dart:typed_data';

class ScReader {
  ScReader(Uint8List bytes) : _data = ByteData.sublistView(bytes);

  final ByteData _data;
  int _offset = 0;

  int get remaining => _data.lengthInBytes - _offset;

  void skip(int length) {
    _offset += length;
  }

  int readUint8() {
    final value = _data.getUint8(_offset);
    _offset += 1;
    return value;
  }

  int readInt32() {
    final value = _data.getInt32(_offset, Endian.big);
    _offset += 4;
    return value;
  }

  int readUint32() {
    final value = _data.getUint32(_offset, Endian.big);
    _offset += 4;
    return value;
  }

  Uint8List readBytes(int length) {
    final bytes = _data.buffer.asUint8List(
      _data.offsetInBytes + _offset,
      length,
    );
    _offset += length;
    return Uint8List.fromList(bytes);
  }

  String readString() {
    final length = readUint32();
    if (length == 0xFFFFFFFF || length == 0) return '';
    return String.fromCharCodes(readBytes(length));
  }
}
