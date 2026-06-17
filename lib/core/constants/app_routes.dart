/// App route path constants
class AppRoutes {
  AppRoutes._();

  // ── Auth / Onboarding ──────────────────────────────────────────────────────
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';

  // ── Shell (bottom nav) ────────────────────────────────────────────────────
  static const String home = '/home';
  static const String calendar = '/calendar';
  static const String profile = '/profile';

  // ── Full-screen routes (above shell, no bottom nav) ───────────────────────
  static const String entryEditor = '/entry/editor';
  static const String entryDetail = '/entry/detail';
  static const String search = '/search';
  static const String themeSelection = '/theme';
  static const String tags = '/tags';
  static const String diaryLock = '/diary-lock';
  static const String exportImport = '/export-import';
  static const String helpCenter = '/help-center';
  static const String aiAssistant = '/ai-assistant';
  static const String bookDashboard = '/books';
  static const String settings = '/settings';
  static const String backupSync = '/backup-sync';
}
