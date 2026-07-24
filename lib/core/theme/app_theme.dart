import 'package:flutter/material.dart';

class AppTheme {
  final Color bg;
  final Color surface;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final bool isDark;

  const AppTheme({
    required this.bg,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.isDark,
  });

  static const dark = AppTheme(
    bg: Color(0xff121212),
    surface: Color(0xff1e1e1e),
    textPrimary: Color(0xffffffff),
    textSecondary: Color(0x99ffffff),
    border: Color(0x33ffffff),
    isDark: true,
  );

  static const light = AppTheme(
    bg: Color(0xfff5f5f5),
    surface: Color(0xffffffff),
    textPrimary: Color(0xff000000),
    textSecondary: Color(0x88000000),
    border: Color(0x22000000),
    isDark: false,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppTheme &&
          runtimeType == other.runtimeType &&
          isDark == other.isDark;

  @override
  int get hashCode => isDark.hashCode;
}
