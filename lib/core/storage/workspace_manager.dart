import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'settings_storage.dart';

class WorkspaceManager {
  static String? get workspacePath => SettingsStorage.workspacePath;

  static Future<String?> pickAndSaveWorkspace() async {
    final selectedDirectory = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select Workspace Directory',
    );

    if (selectedDirectory != null) {
      await SettingsStorage.saveWorkspacePath(selectedDirectory);
      return selectedDirectory;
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
    final path = workspacePath;
    if (path == null || path.isEmpty) return [];

    try {
      return await compute(_scanWorkspaceTask, path);
    } catch (e) {
      debugPrint('No projects: $e');
      return [];
    }
  }

  static Future<List<String>> _scanWorkspaceTask(String path) async {
    final dir = Directory(path);
    if (!dir.existsSync()) return [];

    final projects = <String>[];
    final entities = dir.listSync();

    for (var item in entities) {
      if (item is Directory) {
        final contentFile = File(p.join(item.path, 'content.json'));
        if (contentFile.existsSync()) {
          projects.add(p.basename(item.path));
        }
      }
    }

    return projects;
  }

  static Future<void> clearWorkspace() async {
    await SettingsStorage.clearWorkspacePath();
  }

  static Future<String?> getProjectPath(String projectName) async {
    final workspace = workspacePath;
    if (workspace == null || workspace.isEmpty) return null;

    final projectPath = p.join(workspace, projectName);
    final projectDir = Directory(projectPath);

    if (await projectDir.exists()) {
      return projectPath;
    }
    return null;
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

    final sanitizedName = _sanitizeName(name);
    if (sanitizedName.isEmpty) {
      throw Exception('Invalid project name');
    }

    final projectPath = p.join(workspace, sanitizedName);
    final projectDir = Directory(projectPath);

    if (await projectDir.exists()) {
      throw Exception('Project "$sanitizedName" already exists');
    }

    try {
      await projectDir.create(recursive: true);

      final modId = const Uuid().v4();

      final contentFile = File(p.join(projectPath, 'content.json'));
      final content = _buildMinimalContentJson(
        name: sanitizedName,
        description: description,
        gameVersion: gameVersion,
        modId: modId,
      );
      await contentFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(content),
      );

      if (gameVersion != null && gameVersion.isNotEmpty) {
        await SettingsStorage.saveProjectVersion(sanitizedName, gameVersion);
      }
    } catch (e) {
      if (await projectDir.exists()) {
        await projectDir.delete(recursive: true);
      }
      rethrow;
    }
  }

  static String getProjectVersion(String projectName) {
    return SettingsStorage.getProjectVersion(projectName) ?? '1.0.0';
  }

  static Map<String, dynamic> _buildMinimalContentJson({
    required String name,
    required description,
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

  static String _sanitizeName(String name) {
    final invalidChars = RegExp(r'[<>:"/\\|?*]');
    String sanitized = name.replaceAll(invalidChars, '').trim();

    if (sanitized.isEmpty) {
      sanitized = 'mod_${DateTime.now().millisecondsSinceEpoch}';
    }

    return sanitized;
  }

  static Future<Map<String, dynamic>?> readModContent(
    String projectName,
  ) async {
    final workspace = workspacePath;
    if (workspace == null || workspace.isEmpty) return null;

    final filePath = p.join(workspace, projectName, 'content.json');

    return await compute((path) async {
      final contentFile = File(path);
      if (!contentFile.existsSync()) return null;

      try {
        final content = contentFile.readAsStringSync();
        return jsonDecode(content) as Map<String, dynamic>;
      } catch (e) {
        return null;
      }
    }, filePath);
  }
}
