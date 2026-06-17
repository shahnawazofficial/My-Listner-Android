import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/presentation/widgets/theme/theme_artwork_widget.dart';

class ThemeSelectionScreen extends ConsumerStatefulWidget {
  const ThemeSelectionScreen({super.key});

  @override
  ConsumerState<ThemeSelectionScreen> createState() => _ThemeSelectionScreenState();
}

class _ThemeSelectionScreenState extends ConsumerState<ThemeSelectionScreen> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    // Load currently active theme index
    final currentTheme = ref.read(customThemeProvider);
    final initialIndex = CustomTheme.themes.indexWhere((t) => t.id == currentTheme.id);
    _currentPage = initialIndex != -1 ? initialIndex : 0;
    _pageController = PageController(
      initialPage: _currentPage,
      viewportFraction: 0.8,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeTheme = ref.watch(customThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Themes', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Text(
            'Choose a personalized style',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 15,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 20),

          // Theme PageView Carousel
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              itemCount: CustomTheme.themes.length,
              itemBuilder: (context, index) {
                final theme = CustomTheme.themes[index];
                final isSelected = activeTheme.id == theme.id;
                final isViewing = _currentPage == index;

                return AnimatedScale(
                  scale: isViewing ? 1.0 : 0.9,
                  duration: const Duration(milliseconds: 250),
                  child: AnimatedOpacity(
                    opacity: isViewing ? 1.0 : 0.6,
                    duration: const Duration(milliseconds: 250),
                    child: _ThemePreviewCard(
                      theme: theme,
                      isActive: isSelected,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 24),

          // Apply button & Page indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Indicators
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(CustomTheme.themes.length, (idx) {
                    final isCurrent = _currentPage == idx;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: isCurrent ? 18 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? CustomTheme.themes[_currentPage].primary
                            : (isDark ? Colors.white30 : Colors.black12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),

                // "Use It" Button
                _ApplyButton(
                  theme: CustomTheme.themes[_currentPage],
                  isActive: activeTheme.id == CustomTheme.themes[_currentPage].id,
                  onApply: () async {
                    HapticFeedback.mediumImpact();
                    await ref
                        .read(customThemeProvider.notifier)
                        .setTheme(CustomTheme.themes[_currentPage]);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Applied theme: ${CustomTheme.themes[_currentPage].name} ✨',
                            style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600),
                          ),
                          backgroundColor: CustomTheme.themes[_currentPage].primary,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Theme Preview Card ───────────────────────────────────────────────────────

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.theme,
    required this.isActive,
  });

  final CustomTheme theme;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.navBg,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: isActive ? theme.primary : theme.navBorder,
          width: isActive ? 2.5 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (theme.brightness == Brightness.dark ? Colors.black : theme.primary.withAlpha(20))
                .withAlpha(isActive ? 120 : 60),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Column(
          children: [
            // Preview Header Title
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              color: theme.navBg,
              child: Center(
                child: Text(
                  theme.name,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ),

            // Simulated Screen Mockup
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: theme.bgGradient,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.cardBorder.withAlpha(100), width: 1),
                ),
                child: Stack(
                  children: [
                    // Background artwork miniature
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(23),
                        child: AbsorbPointer(
                          child: ThemeArtworkWidget(
                            artworkType: theme.artworkType,
                            primaryColor: theme.primary,
                          ),
                        ),
                      ),
                    ),

                    // Inner mock contents
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Mock appbar header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(Icons.menu_rounded, color: theme.textSecondary, size: 18),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: theme.cardBg.withAlpha(180),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: theme.cardBorder.withAlpha(60), width: 0.5),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.auto_awesome_rounded, size: 9, color: theme.primary),
                                      const SizedBox(width: 3),
                                      Text(
                                        'MY LISTENER',
                                        style: TextStyle(
                                          fontFamily: 'Nunito',
                                          fontSize: 8,
                                          fontWeight: FontWeight.w800,
                                          color: theme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.search_rounded, color: theme.textSecondary, size: 18),
                              ],
                            ),

                            const Spacer(),

                            // ── CARD PREVIEW ──
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: theme.cardBorder, width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(15),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '15',
                                            style: TextStyle(
                                              fontFamily: 'Nunito',
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                              color: theme.textPrimary,
                                              height: 1.0,
                                            ),
                                          ),
                                          Text(
                                            'JUN',
                                            style: TextStyle(
                                              fontFamily: 'Nunito',
                                              fontSize: 7,
                                              fontWeight: FontWeight.w700,
                                              color: theme.primary,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: theme.primary.withAlpha(30),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Text('😊', style: TextStyle(fontSize: 10)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Beautiful Day',
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Writing diary with lovely colors and styles...',
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 9,
                                      color: theme.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),

                            const Spacer(),

                            // ── NAVIGATION PREVIEW ──
                            Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: theme.navBg,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: theme.navBorder, width: 0.8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  Icon(Icons.calendar_month_rounded, color: theme.navInactive, size: 16),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [theme.primary, theme.primary.withAlpha(150)],
                                      ),
                                    ),
                                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 16),
                                  ),
                                  Icon(Icons.person_rounded, color: theme.navActive, size: 16),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Apply Button ─────────────────────────────────────────────────────────────

class _ApplyButton extends StatelessWidget {
  const _ApplyButton({
    required this.theme,
    required this.isActive,
    required this.onApply,
  });

  final CustomTheme theme;
  final bool isActive;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isActive ? null : onApply,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.primary,
          disabledBackgroundColor: theme.primary.withAlpha(80),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          elevation: isActive ? 0 : 4,
          shadowColor: theme.primary.withAlpha(100),
        ),
        child: Text(
          isActive ? 'Current Active' : 'Use It',
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
