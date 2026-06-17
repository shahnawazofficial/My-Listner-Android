import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/presentation/providers/app_providers.dart';

// ─── Night palette (dynamic custom theme support) ──────────────────────────────

class _NC {
  static late Color bg;
  static late Color nav;
  static late Color navBorder;
  static late Color accent;
  static late Color accentGlow;
  static late Color iconActive;
  static late Color iconInactive;
  static late Color addBtn;
  static late Color addBtnShadow;

  static void update(CustomTheme theme) {
    bg = theme.bgGradient.first;
    nav = theme.navBg;
    navBorder = theme.navBorder;
    accent = theme.primary;
    accentGlow = theme.primary.withAlpha(30);
    iconActive = theme.navActive;
    iconInactive = theme.navInactive;
    addBtn = theme.primary;
    addBtnShadow = theme.primary.withAlpha(80);
  }
}

// ─── Home Shell ────────────────────────────────────────────────────────────────
// Only wraps: Home, Calendar, Profile
// Bottom nav is ONLY visible on these three screens.
// All other screens use parentNavigatorKey: _rootNavigatorKey in the router
// and therefore render above the shell without bottom nav.

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(bottomNavIndexProvider);
    final activeTheme = ref.watch(customThemeProvider);
    _NC.update(activeTheme);

    return Scaffold(
      backgroundColor: _NC.bg,
      extendBody: true,
      // Drawer lives on HomeScreen only — not here — to avoid it
      // appearing on Calendar / Profile tabs.
      body: child,
      bottomNavigationBar: _FloatingNav(
        currentIndex: currentIndex,
        onTap: (index) {
          ref.read(bottomNavIndexProvider.notifier).state = index;
          switch (index) {
            case AppConstants.bottomNavHome:
              context.go(AppRoutes.home);
            case AppConstants.bottomNavCalendar:
              context.go(AppRoutes.calendar);
            case AppConstants.bottomNavSettings:
              context.go(AppRoutes.profile);
          }
        },
        onAdd: () {
          HapticFeedback.mediumImpact();
          // Push above the shell → no bottom nav on editor
          context.push(AppRoutes.entryEditor);
        },
      ),
    );
  }
}

// ─── Custom Floating Navigation ────────────────────────────────────────────────

class _FloatingNav extends StatefulWidget {
  const _FloatingNav({
    required this.currentIndex,
    required this.onTap,
    required this.onAdd,
  });

  final int currentIndex;
  final void Function(int) onTap;
  final VoidCallback onAdd;

  @override
  State<_FloatingNav> createState() => _FloatingNavState();
}

class _FloatingNavState extends State<_FloatingNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: bottomPad + 16,
        top: 10,
      ),
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: _NC.nav,
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: _NC.navBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(120),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: _NC.accent.withAlpha(20),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Calendar
            _NavItem(
              icon: Icons.calendar_month_outlined,
              activeIcon: Icons.calendar_month_rounded,
              label: 'Calendar',
              isActive: widget.currentIndex == AppConstants.bottomNavCalendar,
              onTap: () => widget.onTap(AppConstants.bottomNavCalendar),
            ),

            // Center Add Button
            _AddButton(
              pulseAnim: _pulseAnim,
              onTap: widget.onAdd,
            ),

            // Profile / Settings
            _NavItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'Profile',
              isActive: widget.currentIndex == AppConstants.bottomNavSettings,
              onTap: () => widget.onTap(AppConstants.bottomNavSettings),
            ),
          ],
        ),
      ),
    ).animate().slideY(begin: 0.5, end: 0, duration: 500.ms, curve: Curves.easeOut)
     .fadeIn(duration: 400.ms);
  }
}

// ─── Nav Item ──────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isActive ? _NC.accentGlow : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                color: isActive ? _NC.iconActive : _NC.iconInactive,
                size: 24,
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? _NC.iconActive : _NC.iconInactive,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Central Add Button ────────────────────────────────────────────────────────

class _AddButton extends StatelessWidget {
  const _AddButton({required this.pulseAnim, required this.onTap});
  final Animation<double> pulseAnim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: pulseAnim,
        builder: (_, child) => Transform.scale(
          scale: pulseAnim.value,
          child: child,
        ),
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4DBEFF), Color(0xFF2A7FC7)],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _NC.addBtnShadow,
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: _NC.addBtn.withAlpha(40),
                blurRadius: 30,
                spreadRadius: 8,
              ),
            ],
          ),
          child: const Icon(
            Icons.add_rounded,
            color: Colors.white,
            size: 30,
          ),
        ),
      ),
    );
  }
}
