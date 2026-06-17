import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/core/services/security_service.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/presentation/providers/security_provider.dart';
import 'package:my_listener/presentation/widgets/common/pin_pad.dart';

const _pinLength = 4;

/// Full-screen lock overlay. Shows PIN dots, numpad, and optional biometric button.
/// Calls [LockNotifier.unlock()] on success.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _shakeKey = GlobalKey<ShakeWidgetState>();
  String _enteredPin = '';
  bool _isError = false;
  bool _isChecking = false;
  bool _showBiometric = false;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    final settingsAsync = ref.read(securitySettingsProvider);
    settingsAsync.whenData((settings) {
      if (settings.isBiometricEnabled && settings.isBiometricAvailable) {
        setState(() => _showBiometric = true);
        // Auto-trigger biometric on lock screen open
        Future.delayed(const Duration(milliseconds: 600), _tryBiometric);
      }
    });
  }

  void _addDigit(String digit) {
    if (_isChecking) return;
    if (_enteredPin.length >= _pinLength) return;

    setState(() {
      _isError = false;
      _enteredPin += digit;
    });

    if (_enteredPin.length == _pinLength) {
      _verifyPin();
    }
  }

  void _backspace() {
    if (_enteredPin.isEmpty || _isChecking) return;
    setState(() {
      _isError = false;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  Future<void> _verifyPin() async {
    setState(() => _isChecking = true);

    final service = ref.read(securityServiceProvider);
    final correct = await service.verifyPin(_enteredPin);

    if (!mounted) return;

    if (correct) {
      HapticFeedback.heavyImpact();
      ref.read(lockProvider.notifier).unlock();
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _isError = true;
        _isChecking = false;
      });
      _shakeKey.currentState?.shake();
      // Clear after a short delay
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _enteredPin = '');
    }
  }

  Future<void> _tryBiometric() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);

    final service = ref.read(securityServiceProvider);
    final result = await service.authenticateBiometric();

    if (!mounted) return;
    setState(() => _isChecking = false);

    if (result == BiometricResult.success) {
      HapticFeedback.heavyImpact();
      ref.read(lockProvider.notifier).unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A1435),
                Color(0xFF2D1F6E),
                Color(0xFF1A1435),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),

                // ── App logo ────────────────────────────────────────────
                _AppLogo().animate().scale(
                      delay: 100.ms,
                      duration: 600.ms,
                      curve: Curves.elasticOut,
                    ),

                const SizedBox(height: 12),

                const Text(
                  AppConstants.appName,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ).animate().fadeIn(delay: 300.ms),

                const SizedBox(height: 6),

                Text(
                  'Enter your PIN to continue',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withAlpha(160),
                  ),
                ).animate().fadeIn(delay: 400.ms),

                const Spacer(),

                // ── PIN dots ────────────────────────────────────────────
                ShakeWidget(
                  shakeKey: _shakeKey,
                  child: PinDots(
                    enteredCount: _enteredPin.length,
                    pinLength: _pinLength,
                    isError: _isError,
                  ),
                ).animate().fadeIn(delay: 350.ms),

                if (_isError)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: const Text(
                      'Incorrect PIN. Try again.',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ).animate().fadeIn(duration: 200.ms),
                  )
                else
                  const SizedBox(height: 24),

                const Spacer(flex: 2),

                // ── Numpad ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: PinPad(
                    isDark: true,
                    onDigit: _addDigit,
                    onBackspace: _backspace,
                    showBiometric: _showBiometric,
                    onBiometric: _tryBiometric,
                  ).animate().fadeIn(delay: 500.ms),
                ),

                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: AppGradients.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(120),
            blurRadius: 30,
            spreadRadius: 0,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(Icons.lock_rounded, size: 38, color: Colors.white),
    );
  }
}
