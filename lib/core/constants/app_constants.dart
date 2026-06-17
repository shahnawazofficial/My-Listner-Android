/// App-wide constants for MY Listener
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'MY Listener';
  static const String appTagline = 'Your private digital diary';
  static const String appVersion = '1.0.0';

  // SharedPreferences Keys
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyThemeMode = 'theme_mode';
  static const String keyLoggedIn = 'logged_in';
  static const String keyUserId = 'user_id';
  static const String keyUserName = 'user_name';
  static const String keyUserEmail = 'user_email';

  // Database
  static const String databaseName = 'my_listener.db';
  static const int databaseVersion = 7;

  // Onboarding
  static const int onboardingPageCount = 3;

  // Animation Durations
  static const Duration splashDuration = Duration(milliseconds: 2500);
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationNormal = Duration(milliseconds: 350);
  static const Duration animationSlow = Duration(milliseconds: 600);

  // Padding & Spacing
  static const double paddingXS = 4.0;
  static const double paddingSM = 8.0;
  static const double paddingMD = 16.0;
  static const double paddingLG = 24.0;
  static const double paddingXL = 32.0;
  static const double paddingXXL = 48.0;

  // Border Radius
  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 24.0;
  static const double radiusRound = 100.0;

  // Bottom Nav
  static const int bottomNavHome = 0;
  static const int bottomNavCalendar = 1;
  static const int bottomNavSettings = 2;
}
