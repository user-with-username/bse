import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import '../models/csv_delta.dart';

class ContentJsonManager {
  final String projectPath;

  ContentJsonManager(this.projectPath);

  String get contentFilePath => p.join(projectPath, 'content.json');

  Future<Map<String, dynamic>> _readContent() async {
    final file = File(contentFilePath);
    if (!await file.exists()) {
      return {};
    }
    final content = await file.readAsString();
    try {
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeContent(Map<String, dynamic> content) async {
    final file = File(contentFilePath);
    await file.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(content),
      flush: true,
    );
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
