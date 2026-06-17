import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/presentation/providers/auth_provider.dart';
import 'package:my_listener/presentation/providers/app_providers.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _init();
  }

  Future<void> _init() async {
    // Yield to let the widget tree build finish first
    await Future.delayed(Duration.zero);
    try {
      // Check auth status while splash plays
      await ref.read(authProvider.notifier).checkAuthStatus();
    } catch (e, stackTrace) {
      debugPrint('SPLASH INIT ERROR: $e');
      debugPrint('STACKTRACE: $stackTrace');
    }
    await Future.delayed(AppConstants.splashDuration);
    if (!mounted) return;
    _navigate();
  }

  void _navigate() {
    final authState = ref.read(authProvider);
    final onboardingDone = ref.read(onboardingProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final isGuest = prefs.getBool('guest_mode') ?? false;

    if (!onboardingDone) {
      context.go(AppRoutes.onboarding);
    } else if (authState is AuthAuthenticated || isGuest) {
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.splashGradient,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo container
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withAlpha(80),
                        blurRadius: 40,
                        spreadRadius: 0,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset(
                      'assets/images/my-listner.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                )
                    .animate()
                    .scale(
                      duration: 700.ms,
                      curve: Curves.elasticOut,
                      begin: const Offset(0.3, 0.3),
                    )
                    .fade(duration: 400.ms),

                const SizedBox(height: 28),

                // App name
                const Text(
                  'MY LISTNER',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 400.ms, duration: 600.ms)
                    .slideY(begin: 0.3, end: 0, delay: 400.ms, duration: 600.ms, curve: Curves.easeOut),

                const SizedBox(height: 8),

                Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withAlpha(160),
                    letterSpacing: 0.5,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 700.ms, duration: 600.ms)
                    .slideY(begin: 0.3, end: 0, delay: 700.ms, duration: 600.ms, curve: Curves.easeOut),

                const SizedBox(height: 80),

                // Loading indicator
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    color: AppColors.primary.withAlpha(200),
                    strokeWidth: 2.5,
                    strokeCap: StrokeCap.round,
                  ),
                ).animate().fadeIn(delay: 1000.ms, duration: 400.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
