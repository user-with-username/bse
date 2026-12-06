class VersionUtils {
  static String truncateToMajor(String version) {
    if (version.isEmpty) return version;
    return parseGameMajorVersion(version).toString();
  }

  static int parseGameMajorVersion(String version) {
    final normalized = version.trim();
    final validVersion = RegExp(r'^\d+(?:\.\d+){0,2}$');
    if (!validVersion.hasMatch(normalized)) {
      throw FormatException('Invalid fingerprint game version: $version');
    }

    final major = int.tryParse(normalized.split('.').first);
    if (major == null) {
      throw FormatException('Invalid fingerprint game version: $version');
    }
    return major;
  }

  static String formatGameVersion(dynamic gv) {
    if (gv == null) return '0.0.0';
    final versionStr = gv.toString();
    if (versionStr.length >= 3) {
      return '${versionStr.substring(0, 1)}.'
          '${versionStr.substring(1, 2)}.'
          '${versionStr.substring(2)}';
    }
    return versionStr;
  }
}
