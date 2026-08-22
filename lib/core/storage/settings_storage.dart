import 'package:shared_preferences/shared_preferences.dart';

import '../constants/strings.dart';
import '../theme/app_theme.dart';

class SettingsStorage {
  static const String _keyTheme = 'app_theme';
  static const String _keyLanguage = 'app_language';
  static const String _keyWorkspacePath = 'workspace_path';
  static const String _keyProjectVersionPrefix = 'project_version_';

  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static AppTheme loadTheme() {
    final themeName = _prefs.getString(_keyTheme);
    if (themeName == 'light') {
      return AppTheme.light;
    }
    return AppTheme.dark;
  }

  static Future<void> saveTheme(AppTheme theme) async {
    final themeName = theme == AppTheme.dark ? 'dark' : 'light';
    await _prefs.setString(_keyTheme, themeName);
  }

  static AppLanguage loadLanguage() {
    final langName = _prefs.getString(_keyLanguage);
    if (langName != null) {
      return AppLanguage.values.firstWhere(
        (e) => e.name == langName,
        orElse: () => AppLanguage.ru,
      );
    }
    return AppLanguage.ru;
  }

  static Future<void> saveLanguage(AppLanguage language) async {
    await _prefs.setString(_keyLanguage, language.name);
  }

  static String? get workspacePath => _prefs.getString(_keyWorkspacePath);

  static Future<void> saveWorkspacePath(String path) async {
    await _prefs.setString(_keyWorkspacePath, path);
  }

  static Future<void> clearWorkspacePath() async {
    await _prefs.remove(_keyWorkspacePath);
  }

  static String? getProjectVersion(String projectName) {
    return _prefs.getString('$_keyProjectVersionPrefix$projectName');
  }

  static Future<void> saveProjectVersion(
    String projectName,
    String version,
  ) async {
    await _prefs.setString('$_keyProjectVersionPrefix$projectName', version);
  }
}
