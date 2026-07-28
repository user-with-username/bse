import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:saf/saf.dart';
import '../models/csv_delta.dart';

class ContentJsonManager {
  final String projectPath;
  final Saf _saf = Saf();

  ContentJsonManager(this.projectPath);

  String get contentFilePath => '$projectPath%2Fcontent.json';

  Future<Map<String, dynamic>> _readContent() async {
    try {
      final exists = await _saf.exists(contentFilePath);
      if (!exists) {
        return {};
      }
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
    await _saf.writeFileBytes(
      contentFilePath,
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
