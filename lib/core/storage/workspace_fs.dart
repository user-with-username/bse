import 'dart:io';

import 'package:flutter/services.dart';

class WorkspaceStreamingUnavailableException implements Exception {
  final int fileSizeBytes;

  const WorkspaceStreamingUnavailableException(this.fileSizeBytes);
}

class FsEntry {
  final String uri;
  final String name;
  final bool isDir;

  FsEntry({required this.uri, required this.name, required this.isDir});

  factory FsEntry.fromMap(Map<dynamic, dynamic> map) {
    return FsEntry(uri: map['uri'], name: map['name'], isDir: map['isDir']);
  }
}

class WorkspaceFs {
  static const _channel = MethodChannel('workspace_fs');

  Future<String?> pickDirectory() async {
    return await _channel.invokeMethod<String>('pickDirectory');
  }

  Future<List<FsEntry>> list(String uri) async {
    final result = await _channel.invokeMethod<List>('list', {'uri': uri});

    return result?.map((e) => FsEntry.fromMap(e)).toList() ?? [];
  }

  Future<String> mkdir(String parent, String name) async {
    final result = await _channel.invokeMethod<String>('mkdir', {
      'parent': parent,
      'name': name,
    });
    if (result == null) throw Exception('Failed to create directory');
    return result;
  }

  Future<bool> exists(String parent, String name) async {
    return await _channel.invokeMethod<bool>('exists', {
          'parent': parent,
          'name': name,
        }) ??
        false;
  }

  Future<Uint8List> read(String parent, String name) async {
    return await _channel.invokeMethod<Uint8List>('read', {
          'parent': parent,
          'name': name,
        }) ??
        Uint8List(0);
  }

  Future<void> write(String parent, String name, Uint8List data) async {
    await _channel.invokeMethod('write', {
      'parent': parent,
      'name': name,
      'data': data,
    });
  }

  Future<bool> delete(String parent, String name) async {
    final deleted = await _channel.invokeMethod<bool>('delete', {
      'parent': parent,
      'name': name,
    });
    return deleted ?? false;
  }

  Future<void> readFile(String parent, String name, String targetPath) async {
    await _channel.invokeMethod('readFile', {
      'parent': parent,
      'name': name,
      'targetPath': targetPath,
    });
  }

  Future<void> writeFile(String parent, String name, String localPath) async {
    Future<void> legacyFallback() async {
      final source = File(localPath);
      final length = await source.length();

      const legacyTransferLimit = 4 * 1024 * 1024;
      if (length > legacyTransferLimit) {
        throw WorkspaceStreamingUnavailableException(length);
      }
      await write(parent, name, await source.readAsBytes());
    }

    try {
      await _channel.invokeMethod('writeFile', {
        'parent': parent,
        'name': name,
        'sourcePath': localPath,
      });
    } on MissingPluginException {
      await legacyFallback();
    } on PlatformException catch (error) {
      if (error.code != 'not_implemented' && error.code != 'notImplemented')
        rethrow;
      await legacyFallback();
    }
  }
}
