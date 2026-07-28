class VersionUtils {
  static String truncateToMajor(String version) {
    if (version.isEmpty) return version;
    
    final parts = version.split('.');
    if (parts.isEmpty) return version;
    
    return parts.first;
  }
}