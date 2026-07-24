import 'package:bse/core/storage/settings_storage.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/strings.dart';
import '../../../core/theme/app_theme.dart';

class MainState {
  AppTheme theme = SettingsStorage.loadTheme();
  late AppTheme nextTheme;
  AppLanguage language = SettingsStorage.loadLanguage();

  Offset touchPoint = Offset.zero;
  bool isThemeChanging = false;
  bool isDialogOpen = false;

  MainState() {
    nextTheme = (theme == AppTheme.dark) ? AppTheme.light : AppTheme.dark;
  }

  void startThemeChange(Offset origin) {
    touchPoint = origin;
    nextTheme = (theme == AppTheme.dark) ? AppTheme.light : AppTheme.dark;
    isThemeChanging = true;
  }

  void finishThemeChange() {
    theme = nextTheme;
    isThemeChanging = false;
    SettingsStorage.saveTheme(theme);
  }

  void switchLanguage() {
    language = (language == AppLanguage.ru) ? AppLanguage.en : AppLanguage.ru;
    SettingsStorage.saveLanguage(language);
  }
}
