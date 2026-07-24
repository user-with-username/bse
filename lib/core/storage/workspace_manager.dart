import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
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
      final dir = Directory(path);
      if (!await dir.exists()) return [];

      return await dir
          .list()
          .where((e) => e is Directory)
          .map((e) => e.path.split(Platform.pathSeparator).last)
          .toList();
    } catch (e) {
      debugPrint('Ошибка загрузки рабочей папки: $e');
      return [];
    }
  }

  static Future<void> clearWorkspace() async {
    await SettingsStorage.clearWorkspacePath();
  }
}
