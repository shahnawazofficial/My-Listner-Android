import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/services/security_service.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/presentation/providers/security_provider.dart';
import 'package:my_listener/presentation/screens/security/set_pin_screen.dart';

class DiaryLockScreen extends ConsumerStatefulWidget {
  const DiaryLockScreen({super.key});

  @override
  ConsumerState<DiaryLockScreen> createState() => _DiaryLockScreenState();
}

class _DiaryLockScreenState extends ConsumerState<DiaryLockScreen> {
  void _openSetPin({required bool isChanging}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SetPinScreen(isChanging: isChanging),
      ),
    );
    if (result == true) {
      ref.invalidate(securitySettingsProvider);
    }
  }

  void _disablePin() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        title: const Text('Disable Lock', style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to disable PIN lock?', style: TextStyle(color: Colors.white70, fontFamily: 'Nunito')),
        actions: [
          TextButton(
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          TextButton(
            child: const Text('Disable', style: TextStyle(color: Colors.redAccent, fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (confirm == true) {
      HapticFeedback.mediumImpact();
      await ref.read(securitySettingsProvider.notifier).disablePin();
    }
  }

  void _toggleBiometric(bool val) async {
    HapticFeedback.lightImpact();
    if (val) {
      final result = await ref.read(securityServiceProvider).authenticateBiometric();
      if (result == BiometricResult.success) {
        await ref.read(securitySettingsProvider.notifier).setBiometricEnabled(true);
      }
    } else {
      await ref.read(securitySettingsProvider.notifier).setBiometricEnabled(false);
    }
  }

  void _showAutoLockSheet(int? currentSeconds) async {
    HapticFeedback.lightImpact();
    final result = await showModalBottomSheet<int?>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AutoLockOptionsSheet(selectedSeconds: currentSeconds),
    );
    if (result != null || (result == null && currentSeconds != null)) {
      await ref.read(securitySettingsProvider.notifier).setAutoLockSeconds(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customTheme = ref.watch(customThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final securitySettings = ref.watch(securitySettingsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Diary Lock',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: securitySettings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading security settings: $err')),
        data: (security) {
          final pinEnabled = security.isPinEnabled && security.hasPinSet;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Info Card
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: customTheme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: customTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    Icon(
                      pinEnabled ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
                      color: customTheme.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pinEnabled ? 'Lock is Active' : 'Lock is Inactive',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: customTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pinEnabled
                                ? 'Your diary entries are protected with a PIN code.'
                                : 'Enable a PIN code to keep your personal entries private.',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 12,
                              color: customTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Security List Options
              Card(
                color: customTheme.cardBg,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: customTheme.cardBorder),
                ),
                child: Column(
                  children: [
                    // Toggle PIN Lock
                    SwitchListTile(
                      value: pinEnabled,
                      onChanged: (val) {
                        if (val) {
                          _openSetPin(isChanging: false);
                        } else {
                          _disablePin();
                        }
                      },
                      title: Text(
                        'PIN Lock',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w700,
                          color: customTheme.textPrimary,
                        ),
                      ),
                      secondary: Icon(Icons.pin_rounded, color: customTheme.primary),
                      activeColor: customTheme.primary,
                    ),

                    if (pinEnabled) ...[
                      const Divider(height: 1, indent: 56),
                      // Change PIN
                      ListTile(
                        onTap: () => _openSetPin(isChanging: true),
                        title: Text(
                          'Change PIN',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            color: customTheme.textPrimary,
                          ),
                        ),
                        leading: Icon(Icons.edit_road_rounded, color: customTheme.primary),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),

                      if (security.isBiometricAvailable) ...[
                        const Divider(height: 1, indent: 56),
                        // Biometrics unlock
                        SwitchListTile(
                          value: security.isBiometricEnabled,
                          onChanged: _toggleBiometric,
                          title: Text(
                            'Biometric Unlock',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w700,
                              color: customTheme.textPrimary,
                            ),
                          ),
                          secondary: Icon(Icons.fingerprint_rounded, color: customTheme.primary),
                          activeColor: customTheme.primary,
                        ),
                      ],

                      const Divider(height: 1, indent: 56),
                      // Auto-lock duration
                      ListTile(
                        onTap: () => _showAutoLockSheet(security.autoLockSeconds),
                        title: Text(
                          'Auto Lock',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            color: customTheme.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          autoLockLabel(security.autoLockSeconds),
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: customTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        leading: Icon(Icons.timer_outlined, color: customTheme.primary),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── Auto-lock Sheet ──────────────────────────────────────────────────────────

class _AutoLockOptionsSheet extends StatelessWidget {
  const _AutoLockOptionsSheet({required this.selectedSeconds});
  final int? selectedSeconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0C1327),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            const Text(
              'Select Auto Lock Duration',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            ...autoLockOptions.map((opt) {
              final active = opt == selectedSeconds;
              return ListTile(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(context, opt);
                },
                title: Text(
                  autoLockLabel(opt),
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? AppColors.primary : Colors.white70,
                  ),
                ),
                trailing: active ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
