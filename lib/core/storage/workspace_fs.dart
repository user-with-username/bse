import 'package:flutter/services.dart';

class FsEntry {
  final String uri;
  final String name;
  final bool isDir;

  FsEntry({
    required this.uri,
    required this.name,
    required this.isDir,
  });

  factory FsEntry.fromMap(Map<dynamic, dynamic> map) {
    return FsEntry(
      uri: map['uri'],
      name: map['name'],
      isDir: map['isDir'],
    );
  }
}

class WorkspaceFs {
  static const _channel = MethodChannel('workspace_fs');

  Future<String?> pickDirectory() async {
    return await _channel.invokeMethod<String>('pickDirectory');
  }

  Future<List<FsEntry>> list(String uri) async {
    final result = await _channel.invokeMethod<List>(
      'list',
      {'uri': uri},
    );

    return result?.map((e) => FsEntry.fromMap(e)).toList() ?? [];
  }

  Future<String> mkdir(String parent, String name) async {
    final result = await _channel.invokeMethod<String>(
      'mkdir',
      {
        'parent': parent,
        'name': name,
      },
    );
    if (result == null) throw Exception('Failed to create directory');
    return result;
  }

  Future<bool> exists(String parent, String name) async {
    return await _channel.invokeMethod<bool>(
          'exists',
          {
            'parent': parent,
            'name': name,
          },
        ) ??
        false;
  }

  Future<Uint8List> read(String parent, String name) async {
    return await _channel.invokeMethod<Uint8List>(
          'read',
          {
            'parent': parent,
            'name': name,
          },
        ) ??
        Uint8List(0);
  }

  Future<void> write(
    String parent,
    String name,
    Uint8List data,
  ) async {
    await _channel.invokeMethod(
      'write',
      {
        'parent': parent,
        'name': name,
        'data': data,
      },
    );
  }
}