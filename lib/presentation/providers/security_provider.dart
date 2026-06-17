import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/services/security_service.dart';

// ─── Service Provider ─────────────────────────────────────────────────────────

final securityServiceProvider = Provider<SecurityService>((ref) {
  return SecurityService();
});

// ─── Security Settings Provider ───────────────────────────────────────────────

class SecuritySettingsNotifier extends AsyncNotifier<SecuritySettings> {
  @override
  Future<SecuritySettings> build() async {
    return ref.read(securityServiceProvider).loadSettings();
  }

  SecurityService get _service => ref.read(securityServiceProvider);

  /// Enable PIN for the first time (call after SetPinScreen succeeds)
  Future<void> enablePin(String pin) async {
    await _service.savePin(pin);
    await _refresh();
  }

  /// Change PIN (verify old first in UI, then call this)
  Future<void> changePin(String newPin) async {
    await _service.savePin(newPin);
    await _refresh();
  }

  /// Disable PIN — clears stored hash and disables biometric too
  Future<void> disablePin() async {
    await _service.clearPin();
    await _refresh();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _service.setBiometricEnabled(enabled);
    await _refresh();
  }

  Future<void> setAutoLockSeconds(int? seconds) async {
    await _service.setAutoLockSeconds(seconds);
    await _refresh();
  }

  Future<void> _refresh() async {
    state = await AsyncValue.guard(() => _service.loadSettings());
  }
}

final securitySettingsProvider =
    AsyncNotifierProvider<SecuritySettingsNotifier, SecuritySettings>(() {
  return SecuritySettingsNotifier();
});

// ─── Lock State Provider ──────────────────────────────────────────────────────

/// Tracks whether the app is currently locked (shows LockScreen overlay)
class LockNotifier extends StateNotifier<bool> {
  LockNotifier(this._service) : super(false) {
    _init();
  }

  final SecurityService _service;

  /// Timestamp when the app was last backgrounded
  DateTime? _backgroundedAt;

  Future<void> _init() async {
    try {
      final settings = await _service.loadSettings();
      // Lock on cold start if PIN is enabled
      if (settings.isPinEnabled && settings.hasPinSet) {
        state = true;
      }
    } catch (e, stackTrace) {
      debugPrint('LockNotifier _init error: $e\n$stackTrace');
    }
  }

  /// Call when app is backgrounded (AppLifecycleState.paused)
  void onBackground() {
    _backgroundedAt = DateTime.now();
  }

  /// Call when app resumes (AppLifecycleState.resumed)
  Future<void> onForeground() async {
    final settings = await _service.loadSettings();
    if (!settings.isPinEnabled || !settings.hasPinSet) return;

    // If no backgrounded time recorded, lock to be safe
    if (_backgroundedAt == null) {
      state = true;
      return;
    }

    final elapsed = DateTime.now().difference(_backgroundedAt!);
    final threshold = settings.autoLockSeconds;

    if (threshold == null) {
      // Never auto-lock
      return;
    }

    if (threshold == 0 || elapsed.inSeconds >= threshold) {
      state = true;
    }
  }

  /// Unlock the app after successful PIN or biometric auth
  void unlock() {
    _backgroundedAt = null;
    state = false;
  }

  /// Manually lock the app
  void lock() {
    state = true;
  }
}

final lockProvider = StateNotifierProvider<LockNotifier, bool>((ref) {
  return LockNotifier(ref.read(securityServiceProvider));
});

// ─── Auto-lock duration options ───────────────────────────────────────────────

/// The set of selectable auto-lock durations (in seconds).
/// null = never.
const autoLockOptions = <int?>[
  0,    // Immediately
  60,   // 1 minute
  300,  // 5 minutes
  900,  // 15 minutes
  1800, // 30 minutes
  null, // Never
];

String autoLockLabel(int? seconds) {
  if (seconds == null) return 'Never';
  if (seconds == 0) return 'Immediately';
  final mins = seconds ~/ 60;
  return 'After $mins ${mins == 1 ? 'minute' : 'minutes'}';
}
