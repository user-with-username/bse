import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:path/path.dart' as p;

class FsEntry {
  /// На Windows это обычный путь: `C:\Users\...\mods\my_mod`.
  final String uri;
  final String name;
  final bool isDir;

  FsEntry({required this.uri, required this.name, required this.isDir});

  @override
  String toString() => 'FsEntry(uri: $uri, name: $name, isDir: $isDir)';
}

class WorkspaceFs {
  Future<String?> pickDirectory() async {
    try {
final path = await fp.FilePicker.getDirectoryPath(
  dialogTitle: 'Выберите рабочую папку',
  windowsOptions: const fp.WindowsOptions(lockParentWindow: true),
);
      if (path == null || path.isEmpty) return null;
      return p.normalize(path);
    } catch (_) {
      return null;
    }
  }

  Future<List<FsEntry>> list(String uri) async {
    final dir = Directory(uri);
    if (!await dir.exists()) return const [];

    final result = <FsEntry>[];
    await for (final entity in dir.list(followLinks: false)) {
      final isDir = entity is Directory;
      result.add(
        FsEntry(
          uri: entity.path,
          name: p.basename(entity.path),
          isDir: isDir,
        ),
      );
    }
    return result;
  }

  Future<String> mkdir(String parent, String name) async {
    final fullPath = p.join(parent, name);
    await Directory(fullPath).create(recursive: true);
    return fullPath;
  }

  Future<bool> exists(String parent, String name) async {
    final fullPath = p.join(parent, name);
    if (await File(fullPath).exists()) return true;
    return Directory(fullPath).exists();
  }

  Future<Uint8List> read(String parent, String name) async {
    final fullPath = p.join(parent, name);
    final file = File(fullPath);
    if (!await file.exists()) {
      throw Exception('File not found: $name');
    }
    return file.readAsBytes();
  }

  Future<void> write(String parent, String name, Uint8List data) async {
    final fullPath = p.join(parent, name);
    final file = File(fullPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data, flush: true);
  }
}