import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';

class LeftDrawer extends ConsumerWidget {
  const LeftDrawer({super.key});

  void _shareApp(BuildContext context, CustomTheme theme) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.share_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'Share MY Listener',
              style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: const Text(
          'Spread the word! Copy the link below to share MY Listener with your friends.',
          style: TextStyle(color: Colors.white70, fontFamily: 'Nunito', fontSize: 13),
        ),
        actions: [
          TextButton(
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            onPressed: () {
              Clipboard.setData(const ClipboardData(
                text: 'https://play.google.com/store/apps/details?id=com.mylistener.app',
              ));
              HapticFeedback.lightImpact();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('App link copied to clipboard! 📋')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('Copy Link',
                style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showFamilyAppInfo(BuildContext context, CustomTheme theme) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.check_box_outlined, color: theme.primary),
            const SizedBox(width: 8),
            const Text(
              'To-do List App',
              style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: const Text(
          'Looking for a clean task tracker? Try our free To-do List companion app to organize your daily schedule, goals, and checklists.',
          style: TextStyle(color: Colors.white70, fontFamily: 'Nunito', fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            child: const Text('Close', style: TextStyle(fontFamily: 'Nunito')),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Redirecting to App Store... 🚀')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('Get It',
                style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTheme = ref.watch(customThemeProvider);

    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF070E20),
              Color(0xFF0D1730),
              Color(0xFF14244C),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            // ── Drawer Header ───────────────────────────────────────────────
            SafeArea(
              bottom: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: activeTheme.primary.withAlpha(100),
                              width: 1.5,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/my-listner.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MY Listener',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Your private digital diary',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 11,
                                  color: activeTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Active theme chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(10),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withAlpha(15)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: activeTheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            activeTheme.name,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(color: Colors.white10, height: 1, indent: 24, endIndent: 24),

            // ── Menu Items ──────────────────────────────────────────────────
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                children: [
                  _buildMenuItem(
                    icon: Icons.palette_outlined,
                    label: 'Theme',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context); // close drawer
                      context.push(AppRoutes.themeSelection);
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.style_outlined,
                    label: 'Tags',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.tags);
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.lock_outline_rounded,
                    label: 'Diary Lock',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.diaryLock);
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.swap_vert_rounded,
                    label: 'Export & Import',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.exportImport);
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.help_outline_rounded,
                    label: 'Help Center',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.helpCenter);
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.share_rounded,
                    label: 'Share App',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context);
                      _shareApp(context, activeTheme);
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    theme: activeTheme,
                    onTap: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.settings);
                    },
                  ),
                ],
              ),
            ),

            const Divider(color: Colors.white10, height: 1, indent: 24, endIndent: 24),

            // ── Footer: Family Apps ─────────────────────────────────────────
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FAMILY APPS',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: activeTheme.primary,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      onTap: () => _showFamilyAppInfo(context, activeTheme),
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(8),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.check_box_outlined, color: Colors.white70, size: 20),
                      ),
                      title: const Text(
                        'To-do List',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white30, size: 18),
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

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required CustomTheme theme,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: Colors.white.withAlpha(200), size: 20),
      title: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white30, size: 16),
    );
  }
}
