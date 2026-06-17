import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/presentation/providers/auth_provider.dart';
import 'package:my_listener/presentation/providers/app_providers.dart';
import 'package:my_listener/presentation/screens/splash/splash_screen.dart';
import 'package:my_listener/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:my_listener/presentation/screens/auth/login/login_screen.dart';
import 'package:my_listener/presentation/screens/auth/register/register_screen.dart';
import 'package:my_listener/presentation/screens/home/home_shell.dart';
import 'package:my_listener/presentation/screens/home/home_screen.dart';
import 'package:my_listener/presentation/screens/calendar/calendar_screen.dart';
import 'package:my_listener/presentation/screens/settings/settings_screen.dart';
import 'package:my_listener/presentation/screens/entry/entry_editor_screen.dart';
import 'package:my_listener/presentation/screens/entry/entry_detail_screen.dart';
import 'package:my_listener/presentation/screens/search/search_screen.dart';
import 'package:my_listener/presentation/screens/settings/theme_selection_screen.dart';
import 'package:my_listener/presentation/screens/settings/tags_screen.dart';
import 'package:my_listener/presentation/screens/security/diary_lock_screen.dart';
import 'package:my_listener/presentation/screens/settings/export_import_screen.dart';
import 'package:my_listener/presentation/screens/settings/help_center_screen.dart';
import 'package:my_listener/presentation/screens/ai/ai_assistant_screen.dart';
import 'package:my_listener/presentation/screens/book/book_dashboard_screen.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/presentation/screens/settings/backup_sync_screen.dart';

class GoRouterRefreshNotifier extends ChangeNotifier {
  void refresh() {
    notifyListeners();
  }
}

// ── Navigator Keys ─────────────────────────────────────────────────────────────
// Root navigator: full-screen routes land here (no bottom nav)
final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
// Shell navigator: only Home / Calendar / Profile live here (bottom nav visible)
final _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

// ── Router Provider ───────────────────────────────────────────────────────────
final routerProvider = Provider<GoRouter>((ref) {
  final refreshListenable = GoRouterRefreshNotifier();

  ref.listen(authProvider, (_, __) => refreshListenable.refresh());
  ref.listen(onboardingProvider, (_, __) => refreshListenable.refresh());

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshListenable,
    debugLogDiagnostics: true,

    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final onboardingComplete = ref.read(onboardingProvider);

      final loc = state.matchedLocation;
      final isSplash = loc == AppRoutes.splash;
      final isOnboarding = loc == AppRoutes.onboarding;
      final isAuth =
          loc == AppRoutes.login || loc == AppRoutes.register;
      final isAuthenticated = authState is AuthAuthenticated;
      final isInitial = authState is AuthInitial;

      if (isSplash) return null;
      if (isInitial) return null;
      if (!onboardingComplete && !isOnboarding) return AppRoutes.onboarding;
      if (isAuthenticated && (isAuth || isOnboarding)) return AppRoutes.home;
      return null;
    },

    routes: [
      // ── Auth / Onboarding ────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // ── Shell: Home / Calendar / Profile (bottom nav visible) ────────────
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            name: 'home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.calendar,
            name: 'calendar',
            builder: (context, state) => const CalendarScreen(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            name: 'profile',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),

      // ── Full-screen routes (root navigator — NO bottom nav) ───────────────

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.backupSync,
        name: 'backupSync',
        builder: (context, state) => const BackupSyncScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.entryEditor,
        name: 'entryEditor',
        builder: (context, state) {
          final entry = state.extra as EntryEntity?;
          return EntryEditorScreen(existingEntry: entry);
        },
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.entryDetail,
        name: 'entryDetail',
        builder: (context, state) {
          final entry = state.extra as EntryEntity;
          return EntryDetailScreen(entry: entry);
        },
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.search,
        name: 'search',
        builder: (context, state) => const SearchScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.themeSelection,
        name: 'themeSelection',
        builder: (context, state) => const ThemeSelectionScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.tags,
        name: 'tags',
        builder: (context, state) => const TagsScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.diaryLock,
        name: 'diaryLock',
        builder: (context, state) => const DiaryLockScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.exportImport,
        name: 'exportImport',
        builder: (context, state) => const ExportImportScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.helpCenter,
        name: 'helpCenter',
        builder: (context, state) => const HelpCenterScreen(),
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.aiAssistant,
        name: 'aiAssistant',
        builder: (context, state) {
          final extra = state.extra as Map<String, String>? ?? {};
          return AIAssistantScreen(
            entryTitle: extra['title'] ?? '',
            entryContent: extra['content'] ?? '',
          );
        },
      ),

      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.bookDashboard,
        name: 'bookDashboard',
        builder: (context, state) => const BookDashboardScreen(),
      ),
    ],

    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.error}'),
      ),
    ),
  );
});
