import 'dart:async';

import 'package:bse/core/api/sc_asset_repository.dart';
import 'package:bse/core/utils/version_utils.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  static final ScAssetRepository _repo = ScAssetRepository();

  static Future<int> fetchGameVersion() async {
    final fingerprint = await _repo.ensureFingerprint();
    return VersionUtils.parseGameMajorVersion(fingerprint.version);
  }

  static Future<List<String>> fetchProjectAssets() async {
    try {
      final fp = await _repo.ensureFingerprint();
      return fp.filePaths;
    } catch (e) {
      debugPrint('Error fetching assets: $e');
      return [];
    }
  }

  static Future<String?> downloadFile(
    String filePath, {
    String? projectDir,
  }) async {
    try {
      return await _repo.downloadAsset(filePath, projectDir: projectDir);
    } catch (e) {
      debugPrint('File download failed ($filePath): $e');
      return null;
    }
  }
}
