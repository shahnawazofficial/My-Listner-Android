import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/core/constants/app_routes.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/core/localization/app_localizations.dart';
import 'package:my_listener/presentation/providers/auth_provider.dart';
import 'package:my_listener/presentation/providers/settings_provider.dart';
import 'package:my_listener/presentation/providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  PackageInfo? _packageInfo;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) setState(() => _packageInfo = info);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Sign Out',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to sign out?',
          style: TextStyle(fontFamily: 'Nunito', color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(
              'Sign Out',
              style: TextStyle(fontFamily: 'Nunito', color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (!mounted) return;
      context.go(AppRoutes.login);
    }
  }

  void _shareApp(CustomTheme theme) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.share_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text('Share MY Listener', style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w800)),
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
              Clipboard.setData(const ClipboardData(text: 'https://play.google.com/store/apps/details?id=com.mylistener.app'));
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
            child: const Text('Copy Link', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _rateUs() {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Thank you for rating us 5 stars! 🌟🥰',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600),
        ),
        backgroundColor: ref.read(customThemeProvider).primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showPrivacyPolicy() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Colors.white),
            SizedBox(width: 8),
            Text('Privacy Policy', style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w800)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Text(
            'MY Listener is committed to keeping your thoughts private. \n\n'
            '• 100% Offline Storage: All your entries, attachments, audio, and mood styles are stored locally on your device\'s SQLite database. \n\n'
            '• Zero Data Sharing: We do not upload, share, or analyze your journals. Your data is solely yours. \n\n'
            '• Secure Locking: Keep your journals locked with PIN or Biometrics options under the Settings -> Diary Lock menu.',
            style: TextStyle(color: Colors.white70, fontFamily: 'Nunito', fontSize: 13, height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('OK', style: TextStyle(fontFamily: 'Nunito')),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  void _selectTime(AppSettings settings, AppSettingsNotifier notifier) async {
    final initialParts = settings.notificationTime.split(':');
    final initialHour = int.tryParse(initialParts[0]) ?? 20;
    final initialMin = int.tryParse(initialParts[1]) ?? 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMin),
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: ref.read(customThemeProvider).primary,
              onPrimary: Colors.white,
              surface: const Color(0xFF0C1327),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final hourStr = picked.hour.toString().padLeft(2, '0');
      final minStr = picked.minute.toString().padLeft(2, '0');
      await notifier.updateNotificationTime('$hourStr:$minStr');
    }
  }

  void _showSelectionSheet<T>({
    required String title,
    required List<T> options,
    required T selected,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelected,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0C1327),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                ...options.map((opt) {
                  final isSelected = opt == selected;
                  return ListTile(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onSelected(opt);
                      Navigator.pop(ctx);
                    },
                    title: Text(
                      labelBuilder(opt),
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? ref.read(customThemeProvider).primary : Colors.white70,
                      ),
                    ),
                    trailing: isSelected ? Icon(Icons.check_rounded, color: ref.read(customThemeProvider).primary) : null,
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = authState is AuthAuthenticated ? authState.user : null;

    final customTheme = ref.watch(customThemeProvider);
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final localizations = AppLocalizations(settings.language);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: customTheme.textPrimary),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              ref.read(bottomNavIndexProvider.notifier).state = AppConstants.bottomNavHome;
              context.go(AppRoutes.home);
            }
          },
        ),
        title: Text(
          localizations.get('settings'),
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // ── Profile card ──────────────────────────────────────────────────
          _ProfileCard(user: user, theme: customTheme)
              .animate()
              .fadeIn(duration: 400.ms)
              .slideY(begin: -0.05, end: 0, duration: 400.ms),

          const SizedBox(height: 24),

          // ── Customize Section ──────────────────────────────────────────────
          _SectionLabel(label: localizations.get('customize'), theme: customTheme),
          const SizedBox(height: 8),

          _SettingsCard(
            theme: customTheme,
            children: [
              // Theme
              ListTile(
                onTap: () => context.push(AppRoutes.themeSelection),
                leading: _SettingIcon(
                  icon: Icons.palette_outlined,
                  color: customTheme.primary,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('theme'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  customTheme.name,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Mood Style (Emoji selection pack)
              ListTile(
                onTap: () {
                  _showSelectionSheet<String>(
                    title: localizations.get('mood_style'),
                    options: ['default', 'kawaii', 'neon', 'classic'],
                    selected: settings.moodStyle,
                    labelBuilder: (val) => val[0].toUpperCase() + val.substring(1),
                    onSelected: (val) => settingsNotifier.updateMoodStyle(val),
                  );
                },
                leading: _SettingIcon(
                  icon: Icons.mood_rounded,
                  color: Colors.amber,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('mood_style'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  settings.moodStyle[0].toUpperCase() + settings.moodStyle.substring(1),
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Tags
              ListTile(
                onTap: () => context.push(AppRoutes.tags),
                leading: _SettingIcon(
                  icon: Icons.style_outlined,
                  color: Colors.purpleAccent,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('tags'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Notification Settings
              SwitchListTile(
                value: settings.notificationsEnabled,
                onChanged: (val) => settingsNotifier.updateNotificationsEnabled(val),
                title: Text(
                  localizations.get('notification'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  settings.notificationsEnabled
                      ? 'Daily reminder at ${settings.notificationTime}'
                      : 'Reminders are turned off',
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                secondary: _SettingIcon(
                  icon: Icons.notifications_none_rounded,
                  color: Colors.teal,
                  theme: customTheme,
                ),
                activeColor: customTheme.primary,
              ),

              if (settings.notificationsEnabled) ...[
                _Divider(theme: customTheme),
                ListTile(
                  onTap: () => _selectTime(settings, settingsNotifier),
                  leading: const SizedBox(width: 36),
                  title: const Text(
                    'Reminder Time',
                    style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        settings.notificationTime,
                        style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: customTheme.primary),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded, size: 16),
                    ],
                  ),
                ),
              ],
              _Divider(theme: customTheme),

              // Diary Lock Settings
              ListTile(
                onTap: () => context.push(AppRoutes.diaryLock),
                leading: _SettingIcon(
                  icon: Icons.lock_outline_rounded,
                  color: Colors.redAccent,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('diary_lock'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // First day of week
              ListTile(
                onTap: () {
                  _showSelectionSheet<String>(
                    title: localizations.get('first_day_of_week'),
                    options: ['auto', 'sunday', 'monday', 'saturday'],
                    selected: settings.firstDayOfWeek,
                    labelBuilder: (val) => val[0].toUpperCase() + val.substring(1),
                    onSelected: (val) => settingsNotifier.updateFirstDayOfWeek(val),
                  );
                },
                leading: _SettingIcon(
                  icon: Icons.first_page_rounded,
                  color: Colors.blueAccent,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('first_day_of_week'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  settings.firstDayOfWeek[0].toUpperCase() + settings.firstDayOfWeek.substring(1),
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Diary Date Format
              ListTile(
                onTap: () {
                  _showSelectionSheet<String>(
                    title: localizations.get('diary_date_format'),
                    options: ['dd MMM, yyyy', 'dd/MM/yyyy', 'MM/dd/yyyy', 'yyyy-MM-dd', 'MMM dd, yyyy'],
                    selected: settings.dateFormat,
                    labelBuilder: (val) => val,
                    onSelected: (val) => settingsNotifier.updateDateFormat(val),
                  );
                },
                leading: _SettingIcon(
                  icon: Icons.date_range_rounded,
                  color: Colors.orangeAccent,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('diary_date_format'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  settings.dateFormat,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Time Format
              ListTile(
                onTap: () {
                  _showSelectionSheet<String>(
                    title: localizations.get('time_format'),
                    options: ['default', '12h', '24h'],
                    selected: settings.timeFormat,
                    labelBuilder: (val) => val == 'default' ? 'Default' : val.toUpperCase(),
                    onSelected: (val) => settingsNotifier.updateTimeFormat(val),
                  );
                },
                leading: _SettingIcon(
                  icon: Icons.timer_outlined,
                  color: Colors.pinkAccent,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('time_format'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  settings.timeFormat == 'default' ? 'Default' : settings.timeFormat.toUpperCase(),
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

          const SizedBox(height: 24),

          // ── Features toggles ───────────────────────────────────────────────
          _SectionLabel(label: 'Preferences', theme: customTheme),
          const SizedBox(height: 8),

          _SettingsCard(
            theme: customTheme,
            children: [
              // Attachment Time Reminder
              SwitchListTile(
                value: settings.attachmentTimeReminder,
                onChanged: (val) => settingsNotifier.updateAttachmentTimeReminder(val),
                title: Text(
                  localizations.get('attachment_time_reminder'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                secondary: _SettingIcon(
                  icon: Icons.attachment_rounded,
                  color: Colors.indigoAccent,
                  theme: customTheme,
                ),
                activeColor: customTheme.primary,
              ),
              _Divider(theme: customTheme),

              // Skip Mood Selection Page
              SwitchListTile(
                value: settings.skipMoodSelectionPage,
                onChanged: (val) => settingsNotifier.updateSkipMoodSelectionPage(val),
                title: Text(
                  localizations.get('skip_mood_selection'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                secondary: _SettingIcon(
                  icon: Icons.skip_next_rounded,
                  color: Colors.cyan,
                  theme: customTheme,
                ),
                activeColor: customTheme.primary,
              ),
              _Divider(theme: customTheme),

              // Keep Previous Background
              SwitchListTile(
                value: settings.keepPreviousBackground,
                onChanged: (val) => settingsNotifier.updateKeepPreviousBackground(val),
                title: Text(
                  localizations.get('keep_prev_background'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                secondary: _SettingIcon(
                  icon: Icons.image_outlined,
                  color: Colors.lightGreen,
                  theme: customTheme,
                ),
                activeColor: customTheme.primary,
              ),
              _Divider(theme: customTheme),

              // Keep Previous Template
              SwitchListTile(
                value: settings.keepPreviousTemplate,
                onChanged: (val) => settingsNotifier.updateKeepPreviousTemplate(val),
                title: Text(
                  localizations.get('keep_prev_template'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                secondary: _SettingIcon(
                  icon: Icons.text_snippet_outlined,
                  color: Colors.lime,
                  theme: customTheme,
                ),
                activeColor: customTheme.primary,
              ),
              _Divider(theme: customTheme),

              // Show "On This Day"
              SwitchListTile(
                value: settings.showOnThisDay,
                onChanged: (val) => settingsNotifier.updateShowOnThisDay(val),
                title: Text(
                  localizations.get('show_on_this_day'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                secondary: _SettingIcon(
                  icon: Icons.history_edu_rounded,
                  color: Colors.deepOrangeAccent,
                  theme: customTheme,
                ),
                activeColor: customTheme.primary,
              ),
            ],
          ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

          const SizedBox(height: 24),

          // ── Export / Backup Section ────────────────────────────────────────
          _SectionLabel(label: 'Backup & Restore', theme: customTheme),
          const SizedBox(height: 8),

          _SettingsCard(
            theme: customTheme,
            children: [
              ListTile(
                onTap: () => context.push(AppRoutes.backupSync),
                leading: _SettingIcon(
                  icon: Icons.cloud_upload_outlined,
                  color: Colors.blue,
                  theme: customTheme,
                ),
                title: const Text(
                  'Cloud Backup & Sync',
                  style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Secure your journal entries online',
                  style: TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),
              ListTile(
                onTap: () => context.push(AppRoutes.exportImport),
                leading: _SettingIcon(
                  icon: Icons.swap_vert_rounded,
                  color: Colors.green,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('export_import'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

          const SizedBox(height: 24),

          // ── About section ──────────────────────────────────────────────────
          _SectionLabel(label: localizations.get('about'), theme: customTheme),
          const SizedBox(height: 8),

          _SettingsCard(
            theme: customTheme,
            children: [
              // Share App
              ListTile(
                onTap: () => _shareApp(customTheme),
                leading: _SettingIcon(
                  icon: Icons.share_rounded,
                  color: customTheme.primary,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('share_app'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Rate Us
              ListTile(
                onTap: _rateUs,
                leading: _SettingIcon(
                  icon: Icons.star_outline_rounded,
                  color: Colors.amber,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('rate_us'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Help Center
              ListTile(
                onTap: () => context.push(AppRoutes.helpCenter),
                leading: _SettingIcon(
                  icon: Icons.help_outline_rounded,
                  color: Colors.teal,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('help_center'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Privacy Policy
              ListTile(
                onTap: _showPrivacyPolicy,
                leading: _SettingIcon(
                  icon: Icons.shield_outlined,
                  color: Colors.indigoAccent,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('privacy_policy'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // Language Localization
              ListTile(
                onTap: () {
                  _showSelectionSheet<String>(
                    title: localizations.get('language'),
                    options: ['en', 'es', 'fr', 'de', 'hi'],
                    selected: settings.language,
                    labelBuilder: (val) => AppLocalizations.languages[val] ?? val,
                    onSelected: (val) => settingsNotifier.updateLanguage(val),
                  );
                },
                leading: _SettingIcon(
                  icon: Icons.language_rounded,
                  color: Colors.pink,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('language'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  AppLocalizations.languages[settings.language] ?? settings.language,
                  style: const TextStyle(fontFamily: 'Nunito', fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              _Divider(theme: customTheme),

              // App Version info
              ListTile(
                leading: _SettingIcon(
                  icon: Icons.info_outline_rounded,
                  color: Colors.blueGrey,
                  theme: customTheme,
                ),
                title: Text(
                  localizations.get('version'),
                  style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
                ),
                trailing: Text(
                  _packageInfo?.version ?? AppConstants.appVersion,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    color: customTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ).animate().fadeIn(delay: 250.ms, duration: 400.ms),

          const SizedBox(height: 24),

          // ── Sign Out Card ──────────────────────────────────────────────────
          if (user != null) ...[
            _SettingsCard(
              theme: customTheme,
              children: [
                ListTile(
                  onTap: _logout,
                  leading: _SettingIcon(
                    icon: Icons.logout_rounded,
                    color: AppColors.error,
                    theme: customTheme,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.error,
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 300.ms, duration: 400.ms),
          ],

          const SizedBox(height: 32),

          Center(
            child: Text(
              'Made with ❤️ for your private thoughts',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                color: customTheme.textHint,
              ),
            ),
          ).animate().fadeIn(delay: 350.ms),

          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

// ─── Profile Card ────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user, required this.theme});

  final dynamic user;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    final isGuest = user == null;
    final name = isGuest ? 'Guest Mode' : (user.name ?? 'User');
    final email = isGuest ? 'Tap to Sign In & Sync Cloud' : (user.email ?? '');
    final initials = isGuest ? 'G' : name.split(' ').take(2).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();

    final cardContent = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.bgGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.cardBorder),
        boxShadow: [
          BoxShadow(
            color: theme.primary.withAlpha(40),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(25),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withAlpha(30)),
            ),
            child: Center(
              child: isGuest
                  ? const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 24)
                  : Text(
                      initials,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    color: Colors.white.withAlpha(180),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (isGuest)
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white70,
            ),
        ],
      ),
    );

    if (isGuest) {
      return GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          context.go(AppRoutes.login);
        },
        child: cardContent,
      );
    }

    return cardContent;
  }
}

// ─── Section Label ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.theme});

  final String label;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
          color: theme.primary,
        ),
      ),
    );
  }
}

// ─── Settings Card Wrapper ───────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children, required this.theme});

  final List<Widget> children;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.cardBorder,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: children),
      ),
    );
  }
}

// ─── Setting Icon ────────────────────────────────────────────────────────────

class _SettingIcon extends StatelessWidget {
  const _SettingIcon({required this.icon, required this.color, required this.theme});

  final IconData icon;
  final Color color;
  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

// ─── Divider ─────────────────────────────────────────────────────────────────

class _Divider extends StatelessWidget {
  const _Divider({required this.theme});

  final CustomTheme theme;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 64,
      endIndent: 16,
      color: theme.cardBorder,
    );
  }
}
