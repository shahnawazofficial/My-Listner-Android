import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/theme_provider.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

class CustomThemeNotifier extends StateNotifier<CustomTheme> {
  CustomThemeNotifier(this._prefs, this._ref) : super(_loadInitialTheme(_prefs));

  final SharedPreferences _prefs;
  final Ref _ref;

  static const String _keyPremiumTheme = 'premium_theme_id';

  static CustomTheme _loadInitialTheme(SharedPreferences prefs) {
    final savedId = prefs.getString(_keyPremiumTheme);
    return CustomTheme.themes.firstWhere(
      (t) => t.id == savedId,
      orElse: () => CustomTheme.defaultTheme,
    );
  }

  Future<void> setTheme(CustomTheme theme) async {
    state = theme;
    await _prefs.setString(_keyPremiumTheme, theme.id);
    
    // Also sync standard theme provider to light/dark
    final themeMode = theme.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;
    _ref.read(themeProvider.notifier).setTheme(themeMode);
  }
}

final customThemeProvider = StateNotifierProvider<CustomThemeNotifier, CustomTheme>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return CustomThemeNotifier(prefs, ref);
});
