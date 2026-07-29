import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:saf/saf.dart';
import '../models/csv_delta.dart';

class ContentJsonManager {
  final String projectDirectoryUri;
  final Saf _saf = Saf();

  ContentJsonManager(this.projectDirectoryUri);

  String get contentFilePath => '$projectDirectoryUri%2Fcontent.json';

  static Future<void> createMinimalContent(
    String projectDirectoryUri, {
    required String name,
    String? description,
    String? gameVersion,
    required String modId,
  }) async {
    final saf = Saf();
    
    final content = _buildMinimalContentJson(
      name: name,
      description: description,
      gameVersion: gameVersion,
      modId: modId,
    );

    final jsonString = const JsonEncoder.withIndent('  ').convert(content);
    final bytes = Uint8List.fromList(utf8.encode(jsonString));

    await saf.writeFileBytes(
      projectDirectoryUri,
      'content.json',
      'application/json',
      bytes,
    );
  }

  static Map<String, dynamic> _buildMinimalContentJson({
    required String name,
    required dynamic description,
    String? gameVersion,
    required String modId,
  }) {
    return {
      '@title': name,
      '@description': description,
      '@gv': int.tryParse(gameVersion?.replaceAll('.', '') ?? '0') ?? 0,
      '@spec': 0,
    };
  }

  Future<Map<String, dynamic>> _readContent() async {
    try {
      final exists = await _saf.exists(contentFilePath);
      if (!exists) return {};
      final bytes = await _saf.readFileBytes(contentFilePath);
      final content = utf8.decode(bytes);
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  Future<void> _writeContent(Map<String, dynamic> content) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(content);
    final bytes = Uint8List.fromList(utf8.encode(jsonString));

    final fileExists = await _saf.exists(contentFilePath);
    if (fileExists) {
      await _saf.delete(contentFilePath);
    }

    await _saf.writeFileBytes(
      projectDirectoryUri,
      'content.json',
      'application/json',
      bytes,
    );
  }

  Future<String> getTitle() async {
    final content = await _readContent();
    final title = content['@title'];
    if (title != null && title.toString().isNotEmpty) {
      return title.toString();
    }
    return 'Unknown Project';
  }

  Future<String> getGameVersion() async {
    final content = await _readContent();
    final gv = content['@gv'];
    if (gv != null) {
      final versionStr = gv.toString();
      if (versionStr.length >= 3) {
        final major = versionStr.substring(0, 1);
        final minor = versionStr.substring(1, 2);
        final patch = versionStr.substring(2);
        return '$major.$minor.$patch';
      }
      return versionStr;
    }
    return '0.0.0';
  }

  Future<void> setGameVersion(String version) async {
    final content = await _readContent();
    content['@gv'] = int.tryParse(version.replaceAll('.', '')) ?? 0;
    await _writeContent(content);
  }

  Future<void> setTitle(String title) async {
    final content = await _readContent();
    content['@title'] = title;
    await _writeContent(content);
  }

  Future<CsvDelta> loadDelta(String tableName) async {
    final content = await _readContent();
    if (content.containsKey(tableName)) {
      return CsvDelta.fromJson(content[tableName]);
    }
    return CsvDelta();
  }

  Future<void> saveDelta(String tableName, CsvDelta delta) async {
    final content = await _readContent();
    if (delta.isEmpty) {
      content.remove(tableName);
    } else {
      content[tableName] = delta.toJson();
    }
    await _writeContent(content);
  }

  Future<CsvDelta> computeAndSaveDelta(
    String tableName,
    List<List<String>> currentData,
    List<List<String>> originalData,
    List<String> headers,
    Map<int, String> rowNameMap,
  ) async {
    final newDelta = CsvDelta.fromDataDifference(
      currentData,
      originalData,
      headers,
      rowNameMap,
    );
    final existing = await loadDelta(tableName);
    final merged = existing.merge(newDelta);
    await saveDelta(tableName, merged);
    return merged;
  }
}
