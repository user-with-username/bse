import 'package:flutter/foundation.dart';

@immutable
class FileNode {
  final String name;
  final String fullPath;
  final bool isDirectory;
  final List<FileNode> children;
  final int depth;

  bool get isFile => !isDirectory;

  const FileNode({
    required this.name,
    required this.fullPath,
    required this.isDirectory,
    this.children = const [],
    this.depth = 0,
  });

  static List<FileNode> buildTree(
    List<String> rawPaths, {
    List<String> directoryPaths = const [],
  }) {
    final directorySet = <String>{};
    void collectDirectories(String path, {required bool includeLast}) {
      final parts = path.split('/').where((p) => p.isNotEmpty).toList();
      String currentPath = '';
      for (int i = 0; i < parts.length; i++) {
        if (!includeLast && i == parts.length - 1) break;
        currentPath = currentPath.isEmpty
            ? parts[i]
            : '$currentPath/${parts[i]}';
        directorySet.add(currentPath);
      }
    }

    for (final path in rawPaths) {
      collectDirectories(path, includeLast: false);
    }
    for (final path in directoryPaths) {
      collectDirectories(path, includeLast: true);
    }

    final Map<String, _TempNode> map = {};
    final allPaths = <String>{...rawPaths, ...directoryPaths};

    for (final path in allPaths) {
      final parts = path.split('/').where((p) => p.isNotEmpty).toList();
      String currentPath = '';

      for (int i = 0; i < parts.length; i++) {
        final part = parts[i];
        final parentPath = currentPath;
        currentPath = currentPath.isEmpty ? part : '$currentPath/$part';

        if (!map.containsKey(currentPath)) {
          final tempNode = _TempNode(
            name: part,
            fullPath: currentPath,
            isDirectory: directorySet.contains(currentPath),
            depth: i,
          );
          map[currentPath] = tempNode;

          if (parentPath.isNotEmpty) {
            map[parentPath]?.children.add(tempNode);
          }
        }
      }
    }

    final topTemp = map.values.where((node) => node.depth == 0).toList();
    return topTemp.map((t) => t.toImmutable()).toList()..sortNodes();
  }
}

class _TempNode {
  final String name;
  final String fullPath;
  final bool isDirectory;
  final int depth;
  final List<_TempNode> children = [];

  _TempNode({
    required this.name,
    required this.fullPath,
    required this.isDirectory,
    required this.depth,
  });

  FileNode toImmutable() {
    return FileNode(
      name: name,
      fullPath: fullPath,
      isDirectory: isDirectory,
      depth: depth,
      children: children.map((c) => c.toImmutable()).toList(),
    );
  }
}

extension _SortList on List<FileNode> {
  void sortNodes() {
    sort((a, b) {
      if (a.isDirectory && !b.isDirectory) return -1;
      if (!a.isDirectory && b.isDirectory) return 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    for (var child in this) {
      if (child.isDirectory) child.children.sortNodes();
    }
  }
}
