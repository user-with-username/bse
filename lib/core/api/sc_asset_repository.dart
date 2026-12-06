import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../storage/file_cache.dart';
import 'sc_client.dart';

class ScFingerprintFile {
  ScFingerprintFile({required this.file, required this.sha});

  final String file;
  final String sha;

  factory ScFingerprintFile.fromJson(Map<String, dynamic> json) {
    return ScFingerprintFile(
      file: (json['file'] ?? '').toString(),
      sha: (json['sha'] ?? '').toString(),
    );
  }
}

class ScFingerprint {
  ScFingerprint({
    required this.sha,
    required this.version,
    required this.files,
  });

  final String sha;
  final String version;
  final List<ScFingerprintFile> files;

  factory ScFingerprint.fromJson(String jsonText) {
    final map = jsonDecode(jsonText) as Map<String, dynamic>;
    final files = (map['files'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ScFingerprintFile.fromJson)
        .toList();
    return ScFingerprint(
      sha: (map['sha'] ?? '').toString(),
      version: (map['version'] ?? '').toString(),
      files: files,
    );
  }

  List<String> get filePaths => files.map((f) => f.file).toList();
}

class ScAssetDownloader {
  ScAssetDownloader({
    required this.contentUrls,
    required this.contentHash,
    required this.outputDir,
    this.maxWorkers = 8,
  });

  final List<String> contentUrls;
  final String contentHash;
  final String outputDir;
  final int maxWorkers;

  Future<void> downloadFingerprint(
    ScFingerprint fingerprint, {
    void Function(String message)? onProgress,
  }) async {
    final queue = <ScFingerprintFile>[...fingerprint.files];
    final total = queue.length;
    var completed = 0;
    var failed = 0;

    Future<void> worker() async {
      final client = http.Client();
      try {
        while (true) {
          final ScFingerprintFile item;
          if (queue.isEmpty) return;
          item = queue.removeAt(0);
          final ok = await _downloadOne(client, item);
          completed++;
          if (!ok) failed++;
          if (completed % 25 == 0 || completed == total) {
            onProgress?.call(
              'Downloaded $completed/$total${failed > 0 ? ' ($failed failed)' : ''}',
            );
          }
        }
      } finally {
        client.close();
      }
    }

    final workers = List.generate(maxWorkers.clamp(1, 16), (_) => worker());
    await Future.wait(workers);
    await _writeMeta(fingerprint);
    if (failed > 0) {
      throw Exception('Failed to download $failed files');
    }
  }

  Future<bool> _downloadOne(http.Client client, ScFingerprintFile item) async {
    final targetPath = p.join(outputDir, item.file);
    final file = File(targetPath);
    await file.parent.create(recursive: true);

    if (await file.exists() && item.sha.isNotEmpty) {
      try {
        final bytes = await file.readAsBytes();
        final digest = _sha1Hex(bytes);
        if (digest == item.sha) return true;
      } catch (_) {}
    }

    for (final base in contentUrls) {
      final cleanBase = base.endsWith('/')
          ? base.substring(0, base.length - 1)
          : base;
      final uri = Uri.parse('$cleanBase/$contentHash/${item.file}');
      try {
        final res = await client.get(uri);
        if (res.statusCode == 200) {
          await file.writeAsBytes(res.bodyBytes, flush: true);
          return true;
        }
      } catch (e) {
        debugPrint('Download error ${item.file}: $e');
      }
    }
    return false;
  }

  Future<void> _writeMeta(ScFingerprint fingerprint) async {
    final dir = Directory(outputDir);
    await dir.create(recursive: true);
    await File(p.join(outputDir, 'fingerprint.json')).writeAsString(
      jsonEncode({
        'sha': fingerprint.sha,
        'version': fingerprint.version,
        'files': fingerprint.files
            .map((e) => {'file': e.file, 'sha': e.sha})
            .toList(),
      }),
    );
    await File(p.join(outputDir, 'version.number'))
        .writeAsString(fingerprint.version);
  }

  static String _sha1Hex(Uint8List bytes) => _Sha1.hash(bytes);
}

class _Sha1 {
  static String hash(Uint8List message) {
    final ml = message.length * 8;
    final withOne = BytesBuilder()
      ..add(message)
      ..addByte(0x80);
    while ((withOne.length % 64) != 56) {
      withOne.addByte(0x00);
    }
    final padded = withOne.toBytes();
    final buf = BytesBuilder()..add(padded);
    final lenData = ByteData(8)..setUint64(0, ml, Endian.big);
    buf.add(lenData.buffer.asUint8List());
    final data = buf.toBytes();

    int h0 = 0x67452301,
        h1 = 0xEFCDAB89,
        h2 = 0x98BADCFE,
        h3 = 0x10325476,
        h4 = 0xC3D2E1F0;
    final w = List<int>.filled(80, 0);
    for (var i = 0; i < data.length; i += 64) {
      for (var j = 0; j < 16; j++) {
        final idx = i + j * 4;
        w[j] =
            ((data[idx] & 0xFF) << 24) |
            ((data[idx + 1] & 0xFF) << 16) |
            ((data[idx + 2] & 0xFF) << 8) |
            (data[idx + 3] & 0xFF);
      }
      for (var j = 16; j < 80; j++) {
        w[j] = _rotl(w[j - 3] ^ w[j - 8] ^ w[j - 14] ^ w[j - 16], 1);
      }
      var a = h0, b = h1, c = h2, d = h3, e = h4;
      for (var j = 0; j < 80; j++) {
        int f, k;
        if (j < 20) {
          f = (b & c) | ((~b) & d);
          k = 0x5A827999;
        } else if (j < 40) {
          f = b ^ c ^ d;
          k = 0x6ED9EBA1;
        } else if (j < 60) {
          f = (b & c) | (b & d) | (c & d);
          k = 0x8F1BBCDC;
        } else {
          f = b ^ c ^ d;
          k = 0xCA62C1D6;
        }
        final temp = (_rotl(a, 5) + f + e + k + w[j]) & 0xFFFFFFFF;
        e = d;
        d = c;
        c = _rotl(b, 30);
        b = a;
        a = temp;
      }
      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
    }
    return [
      h0,
      h1,
      h2,
      h3,
      h4,
    ].map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }

  static int _rotl(int v, int n) => ((v << n) & 0xFFFFFFFF) | (v >>> (32 - n));
}

class ScAssetRepository {
  ScAssetRepository({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;
  ScFingerprint? _fingerprint;
  List<String> _contentUrls = const [];
  String _contentHash = '';

  ScFingerprint? get fingerprint => _fingerprint;

  Future<ScFingerprint> ensureFingerprint() async {
    if (_fingerprint != null) return _fingerprint!;
    final client = ScClient();
    final hello = await client.hello();
    if (hello.status != HelloServerStatus.ok || hello.fingerprintJson.isEmpty) {
      throw Exception('Failed to fetch SC fingerprint from official server');
    }
    final fp = ScFingerprint.fromJson(hello.fingerprintJson);
    _fingerprint = fp;
    _contentHash = fp.sha;
    _contentUrls = [
      hello.contentUrl,
      hello.assetsUrl,
      hello.assetsUrl2,
    ].where((u) => u.isNotEmpty).toList();
    return fp;
  }

  Future<String?> downloadAsset(String filePath, {String? projectDir}) async {
    final cacheKey = projectDir != null ? '$projectDir/$filePath' : filePath;
    final cached = await FileCache.get(cacheKey);
    if (cached != null) return cached;

    final fp = await ensureFingerprint();
    final urls = _contentUrls;
    final hash = _contentHash.isNotEmpty ? _contentHash : fp.sha;

    for (final base in urls) {
      final cleanBase = base.endsWith('/')
          ? base.substring(0, base.length - 1)
          : base;
      final uri = Uri.parse('$cleanBase/$hash/$filePath');
      try {
        final res = await _http.get(uri);
        if (res.statusCode == 200) {
          final targetPath = await FileCache.pathFor(cacheKey);
          final file = File(targetPath);
          await file.parent.create(recursive: true);
          await file.writeAsBytes(res.bodyBytes, flush: true);
          return targetPath;
        }
      } catch (e) {
        debugPrint('SC download failed $filePath from $base: $e');
      }
    }
    return null;
  }

  void dispose() {
    _http.close();
  }
}
