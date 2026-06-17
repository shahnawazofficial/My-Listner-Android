import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/extensions/context_extension.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/presentation/providers/app_providers.dart';

// ─── Onboarding data ─────────────────────────────────────────────────────────

class _OnboardingPage {
  const _OnboardingPage({
    required this.icon,
    required this.gradient,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final List<Color> gradient;
  final String title;
  final String subtitle;
}

const _pages = [
  _OnboardingPage(
    icon: Icons.auto_stories_rounded,
    gradient: [Color(0xFF6C63FF), Color(0xFF9D63FF)],
    title: 'Your Private Space',
    subtitle:
        'Write freely without judgment. MY Listener keeps your thoughts safe and completely private.',
  ),
  _OnboardingPage(
    icon: Icons.edit_note_rounded,
    gradient: [Color(0xFFFF6B6B), Color(0xFFFF9F43)],
    title: 'Capture Every Moment',
    subtitle:
        'Daily entries, memories, reflections — all in one beautiful place that grows with you.',
  ),
  _OnboardingPage(
    icon: Icons.lock_rounded,
    gradient: [Color(0xFF26C6DA), Color(0xFF00BCD4)],
    title: 'Secured & Offline',
    subtitle:
        'Your diary stays on your device. No cloud, no sharing. Total control, always yours.',
  ),
];

// ─── Screen ───────────────────────────────────────────────────────────────────

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) => setState(() => _currentPage = index);

  Future<void> _next() async {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      await ref.read(onboardingProvider.notifier).completeOnboarding();
      if (!mounted) return;
      context.go(AppRoutes.home);
    }
  }

  void _skip() async {
    await ref.read(onboardingProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      body: Stack(
        children: [
          // Page view
          PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: _pages.length,
            itemBuilder: (context, index) => _OnboardingPageView(page: _pages[index]),
          ),

          // Top skip button
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 20,
            child: TextButton(
              onPressed: _skip,
              child: Text(
                'Skip',
                style: TextStyle(
                  color: isDark ? Colors.white70 : AppColors.textSecondaryLight,
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                left: 28,
                right: 28,
                bottom: MediaQuery.paddingOf(context).bottom + 24,
                top: 24,
              ),
              child: Column(
                children: [
                  // Page indicator
                  AnimatedSmoothIndicator(
                    activeIndex: _currentPage,
                    count: _pages.length,
                    effect: WormEffect(
                      dotColor: isDark ? AppColors.dividerDark : AppColors.dividerLight,
                      activeDotColor: AppColors.primary,
                      dotHeight: 8,
                      dotWidth: 8,
                      type: WormType.thin,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Next / Get Started button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Page View Item ──────────────────────────────────────────────────────────

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final size = context.screenSize;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(height: size.height * 0.15),

          // Illustration circle
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: page.gradient,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: page.gradient.first.withAlpha(80),
                  blurRadius: 40,
                  spreadRadius: 0,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Icon(page.icon, size: 90, color: Colors.white),
          )
              .animate()
              .scale(duration: 600.ms, curve: Curves.elasticOut)
              .fade(duration: 400.ms),

          SizedBox(height: size.height * 0.07),

          Text(
            page.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: context.isDarkMode ? Colors.white : AppColors.textPrimaryLight,
              height: 1.2,
            ),
          ).animate().fadeIn(delay: 200.ms, duration: 500.ms).slideY(
                begin: 0.2,
                end: 0,
                delay: 200.ms,
                duration: 500.ms,
                curve: Curves.easeOut,
              ),

          const SizedBox(height: 16),

          Text(
            page.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: context.isDarkMode
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              height: 1.6,
            ),
          ).animate().fadeIn(delay: 350.ms, duration: 500.ms),
        ],
      ),
    );
  }
}
