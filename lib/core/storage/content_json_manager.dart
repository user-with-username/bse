import 'dart:convert';
import 'dart:typed_data';

import '../models/csv_delta.dart';
import 'workspace_fs.dart';

class ContentJsonManager {
  final String projectDirectoryUri;
  final WorkspaceFs _fs;

  ContentJsonManager(this.projectDirectoryUri, this._fs);

  static Future<void> createMinimalContent(
    String projectDirectoryUri, {
    required String name,
    String? description,
    String? gameVersion,
    required String modId,
    required WorkspaceFs fs,
  }) async {
    final content = _buildMinimalContentJson(
      name: name,
      description: description,
      gameVersion: gameVersion,
      modId: modId,
    );

    final jsonString = const JsonEncoder.withIndent('  ').convert(content);

    await fs.write(
      projectDirectoryUri,
      'content.json',
      Uint8List.fromList(utf8.encode(jsonString)),
    );
  }

  static Map<String, dynamic> _buildMinimalContentJson({
    required String name,
    dynamic description,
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
      final exists = await _fs.exists(projectDirectoryUri, 'content.json');

      if (!exists) {
        return {};
      }

      final bytes = await _fs.read(projectDirectoryUri, 'content.json');
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeContent(Map<String, dynamic> content) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(content);

    await _fs.write(
      projectDirectoryUri,
      'content.json',
      Uint8List.fromList(utf8.encode(jsonString)),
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
        return '${versionStr.substring(0, 1)}.'
            '${versionStr.substring(1, 2)}.'
            '${versionStr.substring(2)}';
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
