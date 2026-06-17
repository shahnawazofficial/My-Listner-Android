import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/core/constants/app_constants.dart';

// ─── State ────────────────────────────────────────────────────────────────────

class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier(this._prefs) : super(_loadInitialTheme(_prefs));

  final SharedPreferences _prefs;

  static ThemeMode _loadInitialTheme(SharedPreferences prefs) {
    final saved = prefs.getString(AppConstants.keyThemeMode);
    switch (saved) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  void setTheme(ThemeMode mode) {
    state = mode;
    _prefs.setString(AppConstants.keyThemeMode, mode.name);
  }

  void toggleTheme() {
    if (state == ThemeMode.light) {
      setTheme(ThemeMode.dark);
    } else {
      setTheme(ThemeMode.light);
    }
  }

  bool get isDark => state == ThemeMode.dark;
}

// ─── Provider ────────────────────────────────────────────────────────────────

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  // This is initialised in main.dart after SharedPreferences is ready
  throw UnimplementedError('themeProvider must be overridden with a SharedPreferences instance');
});
