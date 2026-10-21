import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'settings_storage.dart';
import 'content_json_manager.dart';
import 'workspace_fs.dart';

class WorkspaceManager {
  static final _fs = WorkspaceFs();

  static String? get workspacePath => SettingsStorage.workspacePath;

  static Future<String?> pickAndSaveWorkspace() async {
    try {
      final path = await _fs.pickDirectory();

      if (path != null) {
        await SettingsStorage.saveWorkspacePath(path);
        return path;
      }
    } catch (e) {
      debugPrint('Error picking workspace: $e');
    }

    return null;
  }

  static Future<String?> getOrSelectWorkspace() async {
    final existing = workspacePath;

    if (existing != null && existing.isNotEmpty) {
      if (Directory(existing).existsSync()) {
        return existing;
      }
      debugPrint('Workspace path is invalid, resetting: $existing');
      await SettingsStorage.clearWorkspacePath();
    }

    return pickAndSaveWorkspace();
  }

  static Future<List<String>> listProjects() async {
    final workspace = workspacePath;

    if (workspace == null || workspace.isEmpty) {
      return [];
    }

    try {
      final entries = await _fs.list(workspace);
      final projects = <String>[];

      for (final entry in entries) {
        if (!entry.isDir) {
          continue;
        }

        if (await _fs.exists(entry.uri, "content.json")) {
          try {
            final bytes = await _fs.read(entry.uri, "content.json");
            final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
            projects.add(json['@title'] ?? entry.name);
          } catch (_) {
            projects.add(entry.name);
          }
        }
      }

      return projects;
    } catch (e) {
      debugPrint('List projects error: $e');
      return [];
    }
  }

  static Future<String?> getProjectPath(String projectName) async {
    final workspace = workspacePath;

    if (workspace == null) {
      return null;
    }

    final entries = await _fs.list(workspace);

    for (final entry in entries) {
      if (!entry.isDir) {
        continue;
      }

      if (!await _fs.exists(entry.uri, "content.json")) {
        continue;
      }

      final bytes = await _fs.read(entry.uri, "content.json");
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

      if (json['@title'] == projectName) {
        return entry.uri;
      }
    }

    return null;
  }

  static Future<String?> getProjectVersion(String projectName) async {
    final projectPath = await getProjectPath(projectName);
    if (projectPath == null) return null;
    final manager = ContentJsonManager(projectPath, _fs);
    try {
      return await manager.getGameVersion();
    } catch (_) {
      return null;
    }
  }

  static Future<void> createProject(
    String name, {
    String? description,
    String? gameVersion,
  }) async {
    final workspace = workspacePath;

    if (workspace == null || workspace.isEmpty) {
      throw Exception('Workspace not selected');
    }

    final modId = const Uuid().v4();

    final projectDir = await _fs.mkdir(workspace, modId);

    await ContentJsonManager.createMinimalContent(
      projectDir,
      name: name,
      description: description,
      gameVersion: gameVersion,
      modId: modId,
      fs: _fs,
    );

    if (gameVersion != null && gameVersion.isNotEmpty) {
      await SettingsStorage.saveProjectVersion(modId, gameVersion);
    }
  }

  static Future<Map<String, dynamic>?> readModContent(
    String projectName,
  ) async {
    final projectPath = await getProjectPath(projectName);

    if (projectPath == null) {
      return null;
    }

    try {
      final bytes = await _fs.read(projectPath, "content.json");
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error reading content: $e');
      return null;
    }
  }
}