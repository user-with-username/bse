import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'sc_reader.dart';
import 'sc_writer.dart';

enum HelloServerStatus { ok, updateRequired, unknown }

class ScHelloResult {
  ScHelloResult({
    required this.status,
    required this.fingerprintJson,
    required this.assetsUrl,
    required this.assetsUrl2,
    required this.contentUrl,
  });

  final HelloServerStatus status;
  final String fingerprintJson;
  final String assetsUrl;
  final String assetsUrl2;
  final String contentUrl;
}

class ScClient {
  ScClient({this.host = 'game.brawlstarsgame.com', this.port = 9339});

  final String host;
  final int port;

  Future<ScHelloResult> hello({
    int major = 0,
    int build = 0,
    int minor = 0,
  }) async {
    final socket = await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 10),
    );
    try {
      final payload = _buildHello(major: major, build: build, minor: minor);
      final response = await _exchange(socket, 10100, payload);
      return _parseHello(response);
    } finally {
      await socket.close();
    }
  }

  Uint8List _buildHello({
    required int major,
    required int build,
    required int minor,
  }) {
    final w = ScWriter();
    w.writeUint32(0);
    w.writeUint32(11);
    w.writeUint32(major);
    w.writeUint32(minor);
    w.writeUint32(build);
    w.writeString('');
    w.writeUint32(2);
    w.writeUint32(2);
    return w.toBytes();
  }

  Future<Uint8List> _exchange(
    Socket socket,
    int messageId,
    Uint8List payload,
  ) async {
    final packet = BytesBuilder();
    packet.add(_u16be(messageId));
    packet.add(_u24be(payload.length));
    packet.add(_u16be(0));
    packet.add(payload);
    socket.add(packet.toBytes());
    await socket.flush();

    final collected = <int>[];
    await for (final data in socket.timeout(const Duration(seconds: 15))) {
      collected.addAll(data);
      if (collected.length >= 7) {
        final len = (collected[2] << 16) | (collected[3] << 8) | collected[4];
        if (collected.length >= 7 + len) {
          return Uint8List.fromList(collected.sublist(7, 7 + len));
        }
      }
    }
    throw const SocketException('Incomplete response from SC server');
  }

  Uint8List _u16be(int v) => Uint8List.fromList([(v >> 8) & 0xFF, v & 0xFF]);
  Uint8List _u24be(int v) =>
      Uint8List.fromList([(v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF]);

  ScHelloResult _parseHello(Uint8List payload) {
    final r = ScReader(payload);
    final statusCode = r.readUint32();
    final status = switch (statusCode) {
      7 => HelloServerStatus.ok,
      8 => HelloServerStatus.updateRequired,
      _ => HelloServerStatus.unknown,
    };

    if (status != HelloServerStatus.ok) {
      return ScHelloResult(
        status: status,
        fingerprintJson: '',
        assetsUrl: '',
        assetsUrl2: '',
        contentUrl: '',
      );
    }

    r.readUint32();
    r.readUint32();
    final contentUrl = r.readString();
    r.readUint32();

    var fingerprintJson = r.readString();
    if (fingerprintJson.isEmpty) {
      if (r.remaining >= 5) r.skip(5);
      final compressedLength = r.readUint32();
      final decompressedLengthBytes = r.readBytes(4);
      final decompressedLength = ByteData.sublistView(decompressedLengthBytes)
          .getUint32(0, Endian.little);
      final compressed = r.readBytes(compressedLength);
      final decompressed = zlib.decode(compressed);
      if (decompressed.length != decompressedLength) {}
      fingerprintJson = utf8.decode(decompressed);
    }

    final assetsUrl = r.readString();
    final assetsUrl2 = r.remaining > 0 ? r.readString() : '';

    return ScHelloResult(
      status: status,
      fingerprintJson: fingerprintJson,
      assetsUrl: assetsUrl,
      assetsUrl2: assetsUrl2,
      contentUrl: contentUrl,
    );
  }
}
