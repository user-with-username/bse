import 'dart:convert';
import 'dart:typed_data';

class ScWriter {
  final BytesBuilder _buffer = BytesBuilder();

  Uint8List toBytes() => _buffer.toBytes();

  void writeUint8(int value) {
    _buffer.addByte(value & 0xFF);
  }

  void writeInt16(int value) {
    final data = ByteData(2)..setInt16(0, value, Endian.big);
    _buffer.add(data.buffer.asUint8List());
  }

  void writeInt32(int value) {
    final data = ByteData(4)..setInt32(0, value, Endian.big);
    _buffer.add(data.buffer.asUint8List());
  }

  void writeUint32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.big);
    _buffer.add(data.buffer.asUint8List());
  }

  void writeBytes(Uint8List bytes) {
    _buffer.add(bytes);
  }

  void writeString(String value) {
    if (value.isEmpty) {
      writeUint32(0xFFFFFFFF);
      return;
    }
    final encoded = utf8.encode(value);
    writeUint32(encoded.length);
    _buffer.add(encoded);
  }
}
