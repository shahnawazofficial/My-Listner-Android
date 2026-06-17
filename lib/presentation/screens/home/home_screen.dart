import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';

import 'package:my_listener/presentation/providers/entry_provider.dart';
import 'package:my_listener/presentation/widgets/home/left_drawer.dart';
import 'package:my_listener/presentation/widgets/theme/theme_artwork_widget.dart';

// ─── Palette for the nighttime theme (custom theme support) ──────────────────

class _NC {
  static late Color bg1;
  static late Color bg2;
  static late Color bg3;
  static late Color card;
  static late Color cardBorder;
  static late Color accent;
  static late Color accentSoft;
  static late Color mountain1;
  static late Color mountain2;
  static late Color star;
  static late Color textPrimary;
  static late Color textSub;
  static late Color textHint;
  static late Color badge;

  static void update(CustomTheme theme) {
    bg1 = theme.bgGradient[0];
    bg2 = theme.bgGradient[1];
    bg3 = theme.bgGradient.length > 2 ? theme.bgGradient[2] : theme.bgGradient[1];
    card = theme.cardBg;
    cardBorder = theme.cardBorder;
    accent = theme.primary;
    accentSoft = theme.primary.withAlpha(150);
    mountain1 = theme.primary.withAlpha(50);
    mountain2 = theme.primary.withAlpha(30);
    star = theme.brightness == Brightness.dark ? const Color(0xFFD4E8FF) : Colors.white;
    textPrimary = theme.textPrimary;
    textSub = theme.textSecondary;
    textHint = theme.textHint;
    badge = theme.primary.withAlpha(40);
  }
}

// ─── Home Screen ─────────────────────────────────────────────────────────────

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _starController;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _starController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      _pulseController.repeat(reverse: true);
      _starController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _starController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(entriesStreamProvider);
    final size = MediaQuery.sizeOf(context);
    final theme = ref.watch(customThemeProvider);
    _NC.update(theme);

    return Scaffold(
      backgroundColor: _NC.bg1,
      extendBody: true,
      extendBodyBehindAppBar: true,
      drawer: const LeftDrawer(),
      body: Stack(
        children: [
          // ── Full-screen background gradient ──
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: theme.bgGradient,
                ),
              ),
            ),
          ),

          // ── Premium Theme Artwork (Stars, clouds, waves, etc.) ──
          Positioned.fill(
            child: ThemeArtworkWidget(
              artworkType: theme.artworkType,
              primaryColor: theme.primary,
            ),
          ),

          // ── Header ────────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _NightHeader(),
          ),

          // ── Content ───────────────────────────────────────────────
          Positioned.fill(
            top: size.height * 0.34,
            child: entriesAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(
                  color: _NC.accent,
                  strokeWidth: 2,
                ),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Something went wrong',
                  style: TextStyle(color: _NC.textSub, fontFamily: 'Nunito'),
                ),
              ),
              data: (entries) => entries.isEmpty
                  ? _EmptyJournalCard(
                      onTap: () => _openEditor(context),
                    )
                  : _TimelineList(
                      entries: entries,
                      onEntryTap: (e) => _openDetail(context, e),
                    ),
            ),
          ),
        ],
      ),
      // Custom floating bottom nav is in HomeShell — FAB here for editor
      floatingActionButton: null,
    );
  }

  Future<void> _openEditor(BuildContext context) async {
    await context.push(AppRoutes.entryEditor);
  }

  Future<void> _openDetail(BuildContext context, EntryEntity entry) async {
    await context.push(AppRoutes.entryDetail, extra: entry);
  }
}

// ─── Top Navigation Bar ───────────────────────────────────────────────────────

class _NightHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Container(
      padding: EdgeInsets.only(top: topPad + 10, left: 20, right: 20, bottom: 12),
      color: Colors.transparent,
      child: Row(
        children: [
          // Hamburger
          _NavIconBtn(
            icon: Icons.menu_rounded,
            onTap: () => Scaffold.of(context).openDrawer(),
          ),

          const Spacer(),

          // Premium badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: _NC.badge.withAlpha(200),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _NC.accent.withAlpha(80), width: 1),
              boxShadow: [
                BoxShadow(
                  color: _NC.accent.withAlpha(30),
                  blurRadius: 12,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MY LISTENER',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _NC.accent,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 600.ms),

          const Spacer(),

          // Search
          _NavIconBtn(
            icon: Icons.search_rounded,
            onTap: () => context.push(AppRoutes.search),
          ),
          const SizedBox(width: 4),
          // Stats / Books
          _NavIconBtn(
            icon: Icons.menu_book_rounded,
            onTap: () => context.push(AppRoutes.bookDashboard),
          ),
        ],
      ),
    );
  }
}

class _NavIconBtn extends StatelessWidget {
  const _NavIconBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _NC.card.withAlpha(160),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _NC.cardBorder, width: 1),
        ),
        child: Icon(icon, color: _NC.textSub, size: 20),
      ),
    );
  }
}

// ─── Empty Journal Card ───────────────────────────────────────────────────────

class _EmptyJournalCard extends StatelessWidget {
  const _EmptyJournalCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size.width * 0.82,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          decoration: BoxDecoration(
            color: _NC.card.withAlpha(220),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _NC.cardBorder, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(80),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: _NC.accent.withAlpha(15),
                blurRadius: 40,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Journal illustration
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _NC.accentSoft.withAlpha(120),
                      _NC.accent.withAlpha(60),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  size: 44,
                  color: _NC.accent,
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scale(
                    begin: const Offset(1.0, 1.0),
                    end: const Offset(1.06, 1.06),
                    duration: 2200.ms,
                    curve: Curves.easeInOut,
                  ),

              const SizedBox(height: 24),

              Text(
                'Every moment matters',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _NC.textPrimary,
                  height: 1.3,
                ),
              ).animate().fadeIn(delay: 200.ms, duration: 500.ms),

              const SizedBox(height: 10),

              Text(
                'Tap to start your journey',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _NC.textSub,
                  height: 1.5,
                ),
              ).animate().fadeIn(delay: 350.ms, duration: 500.ms),

              const SizedBox(height: 28),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_NC.accentSoft, const Color(0xFF1A4A7A)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _NC.accent.withAlpha(100), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: _NC.accent.withAlpha(40),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, size: 16, color: _NC.accent),
                    const SizedBox(width: 8),
                    Text(
                      'Write First Entry',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _NC.textPrimary,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 500.ms, duration: 500.ms),
            ],
          ),
        ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.06, end: 0, duration: 600.ms, curve: Curves.easeOut),
      ),
    );
  }
}

// ─── Timeline List ────────────────────────────────────────────────────────────

class _TimelineList extends StatelessWidget {
  const _TimelineList({required this.entries, required this.onEntryTap});
  final List<EntryEntity> entries;
  final void Function(EntryEntity) onEntryTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
      physics: const BouncingScrollPhysics(),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return _NightEntryCard(
          key: ValueKey(entry.id),
          entry: entry,
          delay: Duration(milliseconds: index * 70),
          onTap: () => onEntryTap(entry),
        );
      },
    );
  }
}

// ─── Night Entry Card ─────────────────────────────────────────────────────────

class _NightEntryCard extends StatelessWidget {
  const _NightEntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    this.delay = Duration.zero,
  });

  final EntryEntity entry;
  final VoidCallback onTap;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('dd').format(entry.createdAt);
    final month = DateFormat('MMM').format(entry.createdAt).toUpperCase();
    final mood = entry.mood;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: _NC.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _NC.cardBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(60),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
            if (mood != null)
              BoxShadow(
                color: mood.color.withAlpha(20),
                blurRadius: 20,
                spreadRadius: 2,
              ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top row: date + mood emoji ─────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date block
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: _NC.textPrimary,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        month,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _NC.accent,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Mood emoji
                  if (mood != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: mood.color.withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: mood.color.withAlpha(60),
                          width: 1,
                        ),
                      ),
                      child: Text(mood.emoji, style: const TextStyle(fontSize: 22)),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Title ───────────────────────────────────────────────
              Text(
                entry.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _NC.textPrimary,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 6),

              // ── Preview ─────────────────────────────────────────────
              Text(
                entry.preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: _NC.textSub,
                  height: 1.55,
                ),
              ),

              // ── Divider + time ──────────────────────────────────────
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 3,
                    height: 3,
                    decoration: BoxDecoration(
                      color: _NC.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('h:mm a').format(entry.createdAt),
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _NC.textHint,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${entry.wordCount}w',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _NC.textHint,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: _NC.textHint,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: delay, duration: 350.ms)
        .slideY(begin: 0.08, end: 0, delay: delay, duration: 350.ms, curve: Curves.easeOut);
  }
}

// ─── Mountain Painter ─────────────────────────────────────────────────────────

class _MountainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back mountain range
    final backPaint = Paint()
      ..color = _NC.mountain2
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.55)
      ..lineTo(w * 0.12, h * 0.18)
      ..lineTo(w * 0.22, h * 0.42)
      ..lineTo(w * 0.35, h * 0.05)
      ..lineTo(w * 0.50, h * 0.35)
      ..lineTo(w * 0.62, h * 0.10)
      ..lineTo(w * 0.78, h * 0.45)
      ..lineTo(w * 0.88, h * 0.20)
      ..lineTo(w, h * 0.38)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backPath, backPaint);

    // Front mountain range
    final frontPaint = Paint()
      ..color = _NC.mountain1
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.72)
      ..lineTo(w * 0.08, h * 0.45)
      ..lineTo(w * 0.18, h * 0.65)
      ..lineTo(w * 0.28, h * 0.30)
      ..lineTo(w * 0.40, h * 0.60)
      ..lineTo(w * 0.52, h * 0.38)
      ..lineTo(w * 0.65, h * 0.68)
      ..lineTo(w * 0.75, h * 0.48)
      ..lineTo(w * 0.85, h * 0.72)
      ..lineTo(w * 0.93, h * 0.55)
      ..lineTo(w, h * 0.70)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(frontPath, frontPaint);

    // Snow caps on front mountains
    final snowPaint = Paint()
      ..color = const Color(0x30D4E8FF)
      ..style = PaintingStyle.fill;
    _drawSnowCap(canvas, snowPaint, Offset(w * 0.28, h * 0.30), 14);
    _drawSnowCap(canvas, snowPaint, Offset(w * 0.52, h * 0.38), 12);
    _drawSnowCap(canvas, snowPaint, Offset(w * 0.75, h * 0.48), 10);
    _drawSnowCap(canvas, snowPaint, Offset(w * 0.93, h * 0.55), 9);
  }

  void _drawSnowCap(Canvas canvas, Paint paint, Offset peak, double size) {
    final path = Path()
      ..moveTo(peak.dx, peak.dy)
      ..lineTo(peak.dx - size, peak.dy + size * 1.4)
      ..lineTo(peak.dx + size, peak.dy + size * 1.4)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_MountainPainter old) => false;
}

// ─── Starfield Painter ────────────────────────────────────────────────────────

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter(this.t);
  final double t;

  static final _rng = math.Random(42);
  static final List<Offset> _positions = List.generate(
    60,
    (_) => Offset(_rng.nextDouble(), _rng.nextDouble()),
  );
  static final List<double> _sizes = List.generate(
    60,
    (_) => _rng.nextDouble() * 2 + 0.5,
  );
  static final List<double> _phases = List.generate(
    60,
    (_) => _rng.nextDouble() * math.pi * 2,
  );

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _positions.length; i++) {
      final alpha = (0.4 + 0.6 * math.sin(_phases[i] + t * math.pi * 2)).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = _NC.star.withAlpha((alpha * 200).round())
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(_positions[i].dx * size.width, _positions[i].dy * size.height),
        _sizes[i],
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => old.t != t;
}
