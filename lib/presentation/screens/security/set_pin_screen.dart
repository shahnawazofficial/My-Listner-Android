import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/presentation/providers/security_provider.dart';
import 'package:my_listener/presentation/widgets/common/pin_pad.dart';

const _pinLength = 4;

enum _SetPinStep { enterNew, confirm, verifyOld }

/// Screen for setting a new PIN or changing an existing one.
/// [isChanging] = true when there is already a PIN set and the user
/// needs to verify the old one first.
class SetPinScreen extends ConsumerStatefulWidget {
  const SetPinScreen({super.key, this.isChanging = false});

  final bool isChanging;

  @override
  ConsumerState<SetPinScreen> createState() => _SetPinScreenState();
}

class _SetPinScreenState extends ConsumerState<SetPinScreen> {
  final _shakeKey = GlobalKey<ShakeWidgetState>();

  _SetPinStep _step = _SetPinStep.enterNew;
  String _entered = '';
  String _newPin = '';
  bool _isError = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.isChanging) _step = _SetPinStep.verifyOld;
  }

  String get _stepTitle {
    return switch (_step) {
      _SetPinStep.verifyOld => 'Enter current PIN',
      _SetPinStep.enterNew => 'Set new PIN',
      _SetPinStep.confirm => 'Confirm PIN',
    };
  }

  String get _stepSubtitle {
    return switch (_step) {
      _SetPinStep.verifyOld => 'Verify your current PIN before changing it.',
      _SetPinStep.enterNew => 'Choose a 4-digit PIN for MY Listener.',
      _SetPinStep.confirm => 'Enter the same PIN again to confirm.',
    };
  }

  void _addDigit(String digit) {
    if (_isBusy || _entered.length >= _pinLength) return;
    setState(() {
      _isError = false;
      _entered += digit;
    });
    if (_entered.length == _pinLength) _onComplete();
  }

  void _backspace() {
    if (_entered.isEmpty || _isBusy) return;
    setState(() {
      _isError = false;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  Future<void> _onComplete() async {
    switch (_step) {
      case _SetPinStep.verifyOld:
        await _verifyOldPin();
      case _SetPinStep.enterNew:
        _captureNew();
      case _SetPinStep.confirm:
        await _confirmPin();
    }
  }

  Future<void> _verifyOldPin() async {
    setState(() => _isBusy = true);
    final service = ref.read(securityServiceProvider);
    final correct = await service.verifyPin(_entered);

    if (!mounted) return;
    if (correct) {
      setState(() {
        _isBusy = false;
        _entered = '';
        _step = _SetPinStep.enterNew;
      });
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _isError = true;
        _isBusy = false;
      });
      _shakeKey.currentState?.shake();
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _entered = '');
    }
  }

  void _captureNew() {
    setState(() {
      _newPin = _entered;
      _entered = '';
      _step = _SetPinStep.confirm;
    });
  }

  Future<void> _confirmPin() async {
    if (_entered != _newPin) {
      HapticFeedback.vibrate();
      setState(() => _isError = true);
      _shakeKey.currentState?.shake();
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      setState(() {
        _entered = '';
        _step = _SetPinStep.enterNew;
        _newPin = '';
      });
      return;
    }

    setState(() => _isBusy = true);
    await ref.read(securitySettingsProvider.notifier).enablePin(_newPin);
    if (!mounted) return;
    HapticFeedback.heavyImpact();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isChanging ? 'PIN changed ✅' : 'PIN enabled 🔒',
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : const Color(0xFFFBFAFF),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          widget.isChanging ? 'Change PIN' : 'Set PIN',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ),
      body: Column(
        children: [
          const Spacer(flex: 2),

          // ── Step indicator ──────────────────────────────────────────────
          _StepIndicator(
            current: _currentStepIndex,
            total: widget.isChanging ? 3 : 2,
            isDark: isDark,
          ).animate().fadeIn(duration: 300.ms),

          const SizedBox(height: 28),

          // ── Title ───────────────────────────────────────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Column(
              key: ValueKey(_step),
              children: [
                Text(
                  _stepTitle,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _stepSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // ── PIN dots ────────────────────────────────────────────────────
          ShakeWidget(
            shakeKey: _shakeKey,
            child: PinDots(
              enteredCount: _entered.length,
              pinLength: _pinLength,
              isError: _isError,
            ),
          ),

          if (_isError)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _step == _SetPinStep.confirm
                    ? 'PINs do not match. Try again.'
                    : 'Incorrect PIN.',
                style: const TextStyle(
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

          // ── Numpad ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: PinPad(
              isDark: isDark,
              onDigit: _addDigit,
              onBackspace: _backspace,
            ),
          ),

          const Spacer(),
        ],
      ),
    );
  }

  int get _currentStepIndex {
    return switch (_step) {
      _SetPinStep.verifyOld => 0,
      _SetPinStep.enterNew => widget.isChanging ? 1 : 0,
      _SetPinStep.confirm => widget.isChanging ? 2 : 1,
    };
  }
}

// ─── Step Indicator ───────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({
    required this.current,
    required this.total,
    required this.isDark,
  });

  final int current;
  final int total;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final active = i <= current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: active
                ? AppColors.primary
                : (isDark ? AppColors.dividerDark : AppColors.dividerLight),
          ),
        );
      }),
    );
  }
}
