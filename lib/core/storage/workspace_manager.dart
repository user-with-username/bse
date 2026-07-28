import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:saf/saf.dart';
import 'package:uuid/uuid.dart';
import 'settings_storage.dart';

class WorkspaceManager {
  static final _saf = Saf();

  static String? get workspacePath => SettingsStorage.workspacePath;

  static Future<String?> pickAndSaveWorkspace() async {
    try {
      final directory = await _saf.pickDirectory();
      if (directory != null) {
        final uri = directory.uri;
        await SettingsStorage.saveWorkspacePath(uri);
        return uri;
      }
    } catch (e) {
      debugPrint('Error picking workspace: $e');
    }
    return null;
  }

  static Future<String?> getOrSelectWorkspace() async {
    if (workspacePath != null && workspacePath!.isNotEmpty) {
      return workspacePath;
    }
    return await pickAndSaveWorkspace();
  }

  static Future<List<String>> listProjects() async {
    final uri = workspacePath;
    if (uri == null || uri.isEmpty) return [];

    try {
      final entries = await _saf.list(uri);
      final projects = <String>[];

      for (final entry in entries) {
        if (entry.isDir == true) {
          final contentUri = '$uri%2F${entry.name}%2Fcontent.json';
          final exists = await _saf.exists(contentUri);
          if (exists) {
            try {
              final bytes = await _saf.readFileBytes(contentUri);
              final content = utf8.decode(bytes);
              final jsonData = jsonDecode(content) as Map<String, dynamic>;
              final projectName = jsonData['@title'] ?? entry.name;
              projects.add(projectName);
            } catch (e) {
              projects.add(entry.name);
            }
          }
        }
      }

      return projects;
    } catch (e) {
      debugPrint('No projects found or error: $e');
      return [];
    }
  }

  static Future<void> clearWorkspace() async {
    await SettingsStorage.clearWorkspacePath();
  }

  static Future<String?> getProjectPath(String projectName) async {
    final uri = workspacePath;
    if (uri == null || uri.isEmpty) return null;
    
    return await _findProjectFolderByTitle(projectName);
  }

  static Future<String?> _findProjectFolderByTitle(String projectTitle) async {
    final uri = workspacePath;
    if (uri == null || uri.isEmpty) return null;

    try {
      final entries = await _saf.list(uri);
      
      for (final entry in entries) {
        if (entry.isDir == true) {
          final contentUri = '$uri%2F${entry.name}%2Fcontent.json';
          final exists = await _saf.exists(contentUri);
          if (exists) {
            try {
              final bytes = await _saf.readFileBytes(contentUri);
              final content = utf8.decode(bytes);
              final jsonData = jsonDecode(content) as Map<String, dynamic>;
              if (jsonData['@title'] == projectTitle) {
                return '$uri%2F${entry.name}';
              }
            } catch (e) {
              continue;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error finding project folder: $e');
    }
    return null;
  }

  static Future<String?> getProjectVersion(String projectName) async {
    return SettingsStorage.getProjectVersion(projectName);
  }

  static Future<void> createProject(
    String name, {
    String? description,
    String? gameVersion,
  }) async {
    final uri = workspacePath;
    if (uri == null || uri.isEmpty) {
      throw Exception('Workspace not selected');
    }

    final modId = const Uuid().v4();
    final folderName = modId;
    
    final projectDir = await _saf.mkdirp(uri, [folderName]);

    final content = _buildMinimalContentJson(
      name: name,
      description: description,
      gameVersion: gameVersion,
      modId: modId,
    );

    final jsonString = const JsonEncoder.withIndent('  ').convert(content);
    final bytes = Uint8List.fromList(utf8.encode(jsonString));

    await _saf.writeFileBytes(
      projectDir.uri,
      'content.json',
      'application/json',
      bytes,
    );

    if (gameVersion != null && gameVersion.isNotEmpty) {
      await SettingsStorage.saveProjectVersion(folderName, gameVersion);
    }
  }

  static Future<Map<String, dynamic>?> readModContent(
    String projectName,
  ) async {
    final uri = workspacePath;
    if (uri == null || uri.isEmpty) return null;

    final projectPath = await _findProjectFolderByTitle(projectName);
    if (projectPath == null) return null;

    final fileUri = '$projectPath%2Fcontent.json';

    try {
      final exists = await _saf.exists(fileUri);
      if (!exists) return null;

      final bytes = await _saf.readFileBytes(fileUri);
      final content = utf8.decode(bytes);
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error reading mod content: $e');
      return null;
    }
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
}