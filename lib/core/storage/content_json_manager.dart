import 'dart:convert';
import 'dart:typed_data';

import '../models/csv_delta.dart';
import 'workspace_fs.dart';

class ContentJsonManager {
  static const String defaultResourceRootName = 'modified';
  static const String scDirectoryName = 'sc';

  final String projectDirectoryUri;
  final WorkspaceFs _fs;

  ContentJsonManager(this.projectDirectoryUri, this._fs);

  static Future<void> createMinimalContent(
    String projectDirectoryUri, {
    required String name,
    required String description,
    required String author,
    required int gameVersion,
    required WorkspaceFs fs,
  }) async {
    final content = _buildMinimalContentJson(
      name: name,
      description: description,
      author: author,
      gameVersion: gameVersion,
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
    required String description,
    required String author,
    required int gameVersion,
  }) {
    return {
      '@title': name,
      '@description': description,
      '@author': author,
      '@gv': gameVersion,
      '@root': defaultResourceRootName,
    };
  }

  Future<Map<String, dynamic>> _readContent() async {
    final exists = await _fs.exists(projectDirectoryUri, 'content.json');
    if (!exists) return {};

    final bytes = await _fs.read(projectDirectoryUri, 'content.json');
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) {
      throw const FormatException('content.json must contain a JSON object');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> _writeContent(Map<String, dynamic> content) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(content);

    await _fs.write(
      projectDirectoryUri,
      'content.json',
      Uint8List.fromList(utf8.encode(jsonString)),
    );
  }

  Future<String?> resolveResourceRootDirectoryUri() async {
    final content = await _readContent();
    final previousRoot = content['@root'];
    final rootName = _normalizeResourceRoot(previousRoot);
    if (previousRoot != rootName) {
      content['@root'] = rootName;
      await _writeContent(content);
    }
    return _resolveDirectoryUri(projectDirectoryUri, rootName, create: false);
  }

  Future<String> ensureResourceRootDirectoryUri() async {
    final content = await _readContent();
    final previousRoot = content['@root'];
    final rootName = _normalizeResourceRoot(previousRoot);
    final directoryUri = await _resolveDirectoryUri(
      projectDirectoryUri,
      rootName,
      create: true,
    );

    if (previousRoot != rootName) {
      content['@root'] = rootName;
      await _writeContent(content);
    }

    if (directoryUri == null) {
      throw StateError('Could not resolve the mod resource directory');
    }
    return directoryUri;
  }

  Future<String?> resolveResourceDirectoryUri(String relativeFilePath) async {
    final parts = _validatedResourcePathParts(relativeFilePath);
    final resourceRootUri = await resolveResourceRootDirectoryUri();
    if (resourceRootUri == null) return null;
    return _resolveDirectoryPath(
      resourceRootUri,
      parts.take(parts.length - 1),
      create: false,
    );
  }

  Future<String> ensureResourceDirectoryUri(String relativeFilePath) async {
    final parts = _validatedResourcePathParts(relativeFilePath);
    final resourceRootUri = await ensureResourceRootDirectoryUri();
    final directoryUri = await _resolveDirectoryPath(
      resourceRootUri,
      parts.take(parts.length - 1),
      create: true,
    );
    if (directoryUri == null) {
      throw StateError('Could not resolve the resource directory');
    }
    return directoryUri;
  }

  Future<String> ensureResourceFolderUri(String relativeFolderPath) async {
    if (relativeFolderPath.trim().isEmpty) {
      return ensureResourceRootDirectoryUri();
    }
    final parts = _validatedResourcePathParts(relativeFolderPath);
    final resourceRootUri = await ensureResourceRootDirectoryUri();
    final directoryUri = await _resolveDirectoryPath(
      resourceRootUri,
      parts,
      create: true,
    );
    if (directoryUri == null) {
      throw StateError('Could not resolve the resource directory');
    }
    return directoryUri;
  }

  Future<bool> deleteResourceEntry(String relativePath) async {
    final parts = _validatedResourcePathParts(relativePath);
    final resourceRootUri = await resolveResourceRootDirectoryUri();
    if (resourceRootUri == null) return false;
    if (parts.length == 1) {
      return _fs.delete(resourceRootUri, parts.first);
    }
    final parentUri = await _resolveDirectoryPath(
      resourceRootUri,
      parts.take(parts.length - 1),
      create: false,
    );
    if (parentUri == null) return false;
    return _fs.delete(parentUri, parts.last);
  }

  Future<bool> isLocalResourcePath(String relativePath) async {
    final files = <String>[];
    final directories = <String>[];
    final resourceRootUri = await resolveResourceRootDirectoryUri();
    if (resourceRootUri == null) return false;
    await _collectResourceEntries(
      resourceRootUri,
      '',
      files,
      directories,
    );
    if (directories.contains(relativePath)) return true;
    if (files.contains(relativePath)) return true;
    final prefix = '$relativePath/';
    return files.any((path) => path.startsWith(prefix));
  }

  Future<({List<String> files, List<String> directories})>
  listResourceEntries() async {
    final files = <String>[];
    final directories = <String>[];
    final resourceRootUri = await resolveResourceRootDirectoryUri();
    if (resourceRootUri == null) {
      return (files: files, directories: directories);
    }
    await _collectResourceEntries(
      resourceRootUri,
      '',
      files,
      directories,
    );
    return (files: files, directories: directories);
  }

  Future<void> _collectResourceEntries(
    String directoryUri,
    String prefix,
    List<String> files,
    List<String> directories,
  ) async {
    final entries = await _fs.list(directoryUri);
    for (final entry in entries) {
      final relativePath = prefix.isEmpty
          ? entry.name
          : '$prefix/${entry.name}';
      if (entry.isDir) {
        directories.add(relativePath);
        await _collectResourceEntries(
          entry.uri,
          relativePath,
          files,
          directories,
        );
      } else {
        files.add(relativePath);
      }
    }
  }

  Future<String?> resolveScDirectoryUri() async {
    final resourceRootUri = await resolveResourceRootDirectoryUri();
    if (resourceRootUri == null) return null;
    return _resolveDirectoryUri(
      resourceRootUri,
      scDirectoryName,
      create: false,
    );
  }

  Future<String> ensureScDirectoryUri() async {
    final resourceRootUri = await ensureResourceRootDirectoryUri();
    final directoryUri = await _resolveDirectoryUri(
      resourceRootUri,
      scDirectoryName,
      create: true,
    );
    if (directoryUri == null) {
      throw StateError('Could not resolve the legacy SC directory');
    }
    return directoryUri;
  }

  Future<bool> resourceFileExists(String relativeFilePath) async {
    final parts = _validatedResourcePathParts(relativeFilePath);
    final directoryUri = await resolveResourceDirectoryUri(relativeFilePath);
    if (directoryUri == null) return false;
    return _fs.exists(directoryUri, parts.last);
  }

  Future<void> writeResourceFile(
    String relativeFilePath,
    String localPath,
  ) async {
    final parts = _validatedResourcePathParts(relativeFilePath);
    final directoryUri = await ensureResourceDirectoryUri(relativeFilePath);
    await _fs.writeFile(directoryUri, parts.last, localPath);
  }

  Future<void> readResourceFile(
    String relativeFilePath,
    String targetPath,
  ) async {
    final parts = _validatedResourcePathParts(relativeFilePath);
    final directoryUri = await resolveResourceDirectoryUri(relativeFilePath);
    if (directoryUri == null || !await _fs.exists(directoryUri, parts.last)) {
      throw StateError('Resource file does not exist: $relativeFilePath');
    }
    await _fs.readFile(directoryUri, parts.last, targetPath);
  }

  List<String> _validatedResourcePathParts(String relativeFilePath) {
    if (relativeFilePath.isEmpty ||
        relativeFilePath.startsWith('/') ||
        relativeFilePath.contains('\\')) {
      throw const FormatException('Invalid fingerprint resource path');
    }
    final parts = relativeFilePath.split('/');
    if (parts.isEmpty ||
        parts.any((part) => part.isEmpty || part == '.' || part == '..')) {
      throw const FormatException('Invalid fingerprint resource path');
    }
    return parts;
  }

  Future<String?> _resolveDirectoryPath(
    String parentUri,
    Iterable<String> directoryNames, {
    required bool create,
  }) async {
    var currentUri = parentUri;
    for (final directoryName in directoryNames) {
      final nextUri = await _resolveDirectoryUri(
        currentUri,
        directoryName,
        create: create,
      );
      if (nextUri == null) return null;
      currentUri = nextUri;
    }
    return currentUri;
  }

  String _normalizeResourceRoot(dynamic value) {
    if (value == null) return defaultResourceRootName;
    if (value is! String) {
      throw const FormatException('content.json @root must be a string');
    }

    final name = value.trim();
    if (name.isEmpty || name == '.') return defaultResourceRootName;
    if (name.contains('.') || name.contains('/') || name.contains('\\')) {
      throw const FormatException(
        'content.json @root must be a single directory name without dots or slashes',
      );
    }
    return name;
  }

  Future<String?> _resolveDirectoryUri(
    String parentUri,
    String directoryName, {
    required bool create,
  }) async {
    final entries = await _fs.list(parentUri);
    for (final entry in entries) {
      if (entry.name != directoryName) continue;
      if (!entry.isDir) {
        throw StateError('Resource path is not a directory: $directoryName');
      }
      return entry.uri;
    }

    if (!create) return null;
    return _fs.mkdir(parentUri, directoryName);
  }

  Future<String> getTitle() async {
    final content = await _readContent();
    final title = content['@title'];

    if (title != null && title.toString().isNotEmpty) {
      return title.toString();
    }

    return 'Unknown Project';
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
    List<String> columnTypes,
  ) async {
    final newDelta = CsvDelta.fromDataDifference(
      currentData,
      originalData,
      headers,
      rowNameMap,
      columnTypes,
    );

    await saveDelta(tableName, newDelta);
    return newDelta;
  }
}
