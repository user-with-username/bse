import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class ScPreparedClipFrame {
  final int frameIndex;
  final bool hasImage;
  final File? imageFile;
  final double pixelsPerSceneUnit;
  final double originX;
  final double originY;
  final List<int> diagnostics;

  const ScPreparedClipFrame({
    required this.frameIndex,
    required this.hasImage,
    required this.imageFile,
    required this.pixelsPerSceneUnit,
    required this.originX,
    required this.originY,
    required this.diagnostics,
  });
}

class ScClipBackgroundPreparer {
  static const MethodChannel _channel = MethodChannel('sc_clip_preparation');
  static const int _cacheVersion = 1;

  static Future<String> scheduleDocument(
    String sourcePath,
    Iterable<int> clipIndices, {
    int maxDimension = 2048,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final clips = clipIndices.toSet().toList(growable: false);
    if (clips.isEmpty) return '';
    final fingerprint = await _channel.invokeMethod<String>(
      'scheduleDocument',
      {
        'sourcePath': sourcePath,
        'cacheRoot': '${directory.path}/sc_clip_frames',
        'clipIndices': clips,
        'maxDimension': maxDimension,
      },
    );
    if (fingerprint == null || fingerprint.isEmpty) {
      throw StateError(
        'Background clip preparation did not return a cache key',
      );
    }
    return fingerprint;
  }

  static Future<List<ScPreparedClipFrame>?> readCompletedClip({
    required String fingerprint,
    required int clipIndex,
    required int maxDimension,
    required int expectedFrames,
  }) async {
    if (fingerprint.isEmpty || expectedFrames <= 1) return null;
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documents.path}/sc_clip_frames/${fingerprint}_c${clipIndex}_d$maxDimension',
    );
    final manifestFile = File('${directory.path}/manifest.json');
    if (!await manifestFile.exists()) return null;

    try {
      final manifest =
          jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
      if (manifest['frameCount'] != expectedFrames ||
          manifest['maxDimension'] != maxDimension ||
          manifest['version'] != _cacheVersion) {
        return null;
      }

      final complete = manifest['complete'] == true;
      final publishedFrames = complete
          ? expectedFrames
          : ((manifest['completedFrames'] as num?)?.toInt() ?? 0)
                .clamp(0, expectedFrames)
                .toInt();
      if (publishedFrames == 0) return null;

      final frames = <ScPreparedClipFrame>[];
      for (var index = 0; index < publishedFrames; index++) {
        final metadataFile = File('${directory.path}/frame_$index.meta.json');
        if (!await metadataFile.exists()) return null;
        final metadata = jsonDecode(
          await metadataFile.readAsString(),
        ) as Map<String, dynamic>;
        final hasImage = metadata['hasImage'] == true;
        final imageFile = File('${directory.path}/frame_$index.png');
        if (hasImage && !await imageFile.exists()) return null;
        final rawDiagnostics = metadata['diagnostics'];
        final diagnostics = rawDiagnostics is List
            ? rawDiagnostics
                  .map((value) => (value as num).toInt())
                  .toList(growable: false)
            : List<int>.filled(8, 0, growable: false);
        if (diagnostics.length != 8) return null;
        frames.add(
          ScPreparedClipFrame(
            frameIndex: index,
            hasImage: hasImage,
            imageFile: hasImage ? imageFile : null,
            pixelsPerSceneUnit: (metadata['scale'] as num?)?.toDouble() ?? 1,
            originX: (metadata['originX'] as num?)?.toDouble() ?? 0,
            originY: (metadata['originY'] as num?)?.toDouble() ?? 0,
            diagnostics: diagnostics,
          ),
        );
      }
      return frames;
    } catch (_) {
      return null;
    }
  }
}
