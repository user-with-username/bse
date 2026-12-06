import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class FileCache {
  static Future<String?> get(String filePath) async {
    try {
      final cacheDir = await getApplicationDocumentsDirectory();
      final fullPath = path.join(cacheDir.path, 'cache', filePath);
      final file = File(fullPath);

      if (await file.exists()) {
        return fullPath;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<String> pathFor(String filePath) async {
    final cacheDir = await getApplicationDocumentsDirectory();
    final cachePath = path.join(cacheDir.path, 'cache');
    final fullPath = path.join(cachePath, filePath);
    await Directory(path.dirname(fullPath)).create(recursive: true);
    return fullPath;
  }

  static Future<String> save(String filePath, List<int> bytes) async {
    final fullPath = await pathFor(filePath);
    await File(fullPath).writeAsBytes(bytes);
    return fullPath;
  }

  static Future<bool> exists(String filePath) async {
    return await get(filePath) != null;
  }

  static Future<void> remove(String filePath) async {
    final cachedPath = await get(filePath);
    if (cachedPath == null) return;
    await File(cachedPath).delete();
  }
}
