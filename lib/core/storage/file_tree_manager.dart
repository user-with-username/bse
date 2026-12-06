import '../../../core/models/file_node.dart';
import '../../../../core/api/api_client.dart';

class FileTreeManager {
  final String projectDir;
  List<FileNode> rootNodes = [];
  final Set<String> expandedPaths = {};
  int totalFiles = 0;

  FileTreeManager(this.projectDir);

  Future<void> loadAssets({
    List<String> localFiles = const [],
    List<String> localDirectories = const [],
  }) async {
    final rawPaths = await ApiClient.fetchProjectAssets();
    final mergedFiles = <String>{...rawPaths, ...localFiles};
    totalFiles = mergedFiles.length;

    rootNodes = FileNode.buildTree(
      mergedFiles.toList(),
      directoryPaths: localDirectories,
    );
  }

  void toggleFolder(String fullPath) {
    if (expandedPaths.contains(fullPath)) {
      expandedPaths.remove(fullPath);
    } else {
      expandedPaths.add(fullPath);
    }
  }

  List<FileNode> getVisibleNodes() {
    final List<FileNode> visible = [];

    void traverse(List<FileNode> nodes) {
      for (final node in nodes) {
        visible.add(node);
        if (node.isDirectory && expandedPaths.contains(node.fullPath)) {
          traverse(node.children);
        }
      }
    }

    traverse(rootNodes);
    return visible;
  }

  List<FileNode> getAllFilesFlat() {
    final List<FileNode> results = [];
    void traverse(List<FileNode> nodes) {
      for (final node in nodes) {
        if (node.isFile) {
          results.add(
            FileNode(
              name: node.name,
              fullPath: node.fullPath,
              isDirectory: false,
              children: const [],
              depth: 0,
            ),
          );
        }
        if (node.isDirectory) {
          traverse(node.children);
        }
      }
    }

    traverse(rootNodes);
    return results;
  }

  List<FileNode> getSearchResults(String query) {
    if (query.isEmpty) return [];
    final List<FileNode> results = [];
    final lowerQuery = query.toLowerCase();
    void traverse(List<FileNode> nodes) {
      for (final node in nodes) {
        if (node.isFile && node.name.toLowerCase().contains(lowerQuery)) {
          results.add(
            FileNode(
              name: node.name,
              fullPath: node.fullPath,
              isDirectory: false,
              children: const [],
              depth: 0,
            ),
          );
        }
        if (node.isDirectory) {
          traverse(node.children);
        }
      }
    }

    traverse(rootNodes);
    return results;
  }

  String formatCount(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]} ',
    );
  }
}
