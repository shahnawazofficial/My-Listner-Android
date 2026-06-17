import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:my_listener/core/router/app_router.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/theme_provider.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';
import 'package:my_listener/presentation/providers/security_provider.dart';
import 'package:my_listener/presentation/screens/security/lock_screen.dart';
import 'package:my_listener/core/services/supabase_service.dart';
import 'package:my_listener/core/services/sync_service.dart';

import 'package:my_listener/core/services/secure_local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase with try-catch to allow guest/offline startup
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      authOptions: const FlutterAuthClientOptions(
        localStorage: SecureLocalStorage(),
      ),
    );
  } catch (e) {
    debugPrint('Supabase failed to initialize: $e');
  }

  // Lock to portrait mode (diary UX)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Transparent system overlays
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        // Eagerly provide SharedPreferences
        sharedPreferencesProvider.overrideWithValue(prefs),
        // Eagerly provide ThemeNotifier with prefs
        themeProvider.overrideWith(
          (ref) => ThemeNotifier(prefs),
        ),
      ],
      child: const MyListenerApp(),
    ),
  );
}

class MyListenerApp extends ConsumerStatefulWidget {
  const MyListenerApp({super.key});

  @override
  ConsumerState<MyListenerApp> createState() => _MyListenerAppState();
}

class _MyListenerAppState extends ConsumerState<MyListenerApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initialize background sync service
    ref.read(syncServiceProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lockNotifier = ref.read(lockProvider.notifier);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        lockNotifier.onBackground();
      case AppLifecycleState.resumed:
        lockNotifier.onForeground();
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeProvider);
    final isLocked = ref.watch(lockProvider);

    return MaterialApp.router(
      title: 'MY Listener',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: router,
      // Lock overlay: rendered on top of the entire app when locked
      builder: (context, child) {
        if (isLocked) {
          return const LockScreen();
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
