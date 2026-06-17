import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

// ─── Onboarding State ─────────────────────────────────────────────────────────

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  return OnboardingNotifier(ref.watch(sharedPreferencesProvider));
});

class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier(this._prefs)
      : super(_prefs.getBool(AppConstants.keyOnboardingComplete) ?? false);

  final SharedPreferences _prefs;

  Future<void> completeOnboarding() async {
    await _prefs.setBool(AppConstants.keyOnboardingComplete, true);
    state = true;
  }
}

// ─── Bottom Nav State ─────────────────────────────────────────────────────────

final bottomNavIndexProvider = StateProvider<int>((ref) => AppConstants.bottomNavHome);
