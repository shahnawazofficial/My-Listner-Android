import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/presentation/providers/settings_provider.dart';
import 'package:my_listener/core/theme/theme_provider.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

void main() {
  test('Riverpod providers initialize correctly', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        themeProvider.overrideWith((ref) => ThemeNotifier(prefs)),
      ],
    );

    // Verify settings provider initializes with defaults
    final settings = container.read(settingsProvider);
    expect(settings.moodStyle, equals('default'));
  });
}
