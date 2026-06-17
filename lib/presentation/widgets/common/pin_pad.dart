import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:my_listener/core/theme/app_theme.dart';

/// PIN dot indicator row — shows [pinLength] hollow dots,
/// filling [enteredCount] of them.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.enteredCount,
    required this.pinLength,
    this.isError = false,
  });

  final int enteredCount;
  final int pinLength;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(pinLength, (i) {
        final filled = i < enteredCount;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isError
                ? AppColors.error.withAlpha(filled ? 220 : 60)
                : filled
                    ? AppColors.primary
                    : Colors.transparent,
            border: Border.all(
              color: isError
                  ? AppColors.error
                  : filled
                      ? AppColors.primary
                      : Colors.white.withAlpha(120),
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}

/// Full PIN numpad (1-9, backspace, 0, and optional biometric key).
/// Calls [onDigit] for digit presses, [onBackspace] for delete,
/// [onBiometric] for the fingerprint key (set null to hide it).
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
    this.showBiometric = false,
    this.isDark = false,
  });

  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;
  final bool showBiometric;
  final bool isDark;

  static const _keys = [
    '1', '2', '3',
    '4', '5', '6',
    '7', '8', '9',
    'bio', '0', 'del',
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.6,
      children: _keys.map((key) => _buildKey(context, key)).toList(),
    );
  }

  Widget _buildKey(BuildContext context, String key) {
    if (key == 'bio') {
      if (!showBiometric || onBiometric == null) {
        return const SizedBox.shrink();
      }
      return _PadKey(
        isDark: isDark,
        onTap: () {
          HapticFeedback.lightImpact();
          onBiometric!();
        },
        child: Icon(
          Icons.fingerprint_rounded,
          size: 30,
          color: isDark ? Colors.white.withAlpha(200) : AppColors.primary,
        ),
      );
    }

    if (key == 'del') {
      return _PadKey(
        isDark: isDark,
        onTap: () {
          HapticFeedback.lightImpact();
          onBackspace();
        },
        child: Icon(
          Icons.backspace_outlined,
          size: 22,
          color: isDark ? Colors.white.withAlpha(200) : AppColors.textPrimaryLight,
        ),
      );
    }

    // Digit key
    return _PadKey(
      isDark: isDark,
      onTap: () {
        HapticFeedback.lightImpact();
        onDigit(key);
      },
      child: Text(
        key,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : AppColors.textPrimaryLight,
        ),
      ),
    );
  }
}

class _PadKey extends StatefulWidget {
  const _PadKey({required this.child, required this.onTap, required this.isDark});

  final Widget child;
  final VoidCallback onTap;
  final bool isDark;

  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _pressed
              ? (widget.isDark
                  ? Colors.white.withAlpha(30)
                  : AppColors.primary.withAlpha(25))
              : Colors.transparent,
        ),
        child: Center(child: widget.child),
      ),
    );
  }
}

/// Shake animation controller helper — call [shake()] to trigger the animation.
class ShakeWidget extends StatefulWidget {
  const ShakeWidget({super.key, required this.child, required this.shakeKey});

  final Widget child;
  final GlobalKey<ShakeWidgetState> shakeKey;

  @override
  State<ShakeWidget> createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget> {
  bool _shaking = false;

  void shake() {
    setState(() => _shaking = true);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _shaking = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return _shaking
        ? widget.child
            .animate()
            .shake(hz: 5, offset: const Offset(6, 0), duration: 450.ms)
        : widget.child;
  }
}
