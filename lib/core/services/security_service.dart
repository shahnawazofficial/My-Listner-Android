import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:flutter/services.dart';

/// Result of a biometric authentication attempt
enum BiometricResult {
  success,
  failed,
  notAvailable,
  notEnrolled,
  cancelled,
  error,
}

/// Central security service — all PIN and biometric operations go here.
/// Uses [FlutterSecureStorage] backed by Android Keystore (encrypted at rest).
class SecurityService {
  SecurityService() : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(
            encryptedSharedPreferences: false,
          ),
        );

  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth = LocalAuthentication();

  // ─── Storage keys ────────────────────────────────────────────────────────

  static const _keyPinHash = 'security_pin_hash';
  static const _keyPinEnabled = 'security_pin_enabled';
  static const _keyBiometricEnabled = 'security_biometric_enabled';
  static const _keyAutoLockSeconds = 'security_auto_lock_seconds';

  // ─── PIN ─────────────────────────────────────────────────────────────────

  /// Hash a plain PIN using SHA-256
  String _hashPin(String pin) {
    final bytes = utf8.encode('my_listener_salt_$pin');
    return sha256.convert(bytes).toString();
  }

  /// Returns true if a PIN has been set
  Future<bool> hasPinSet() async {
    final hash = await _storage.read(key: _keyPinHash);
    return hash != null && hash.isNotEmpty;
  }

  /// Save a new PIN (hashed). Also marks PIN as enabled.
  Future<void> savePin(String pin) async {
    await _storage.write(key: _keyPinHash, value: _hashPin(pin));
    await _storage.write(key: _keyPinEnabled, value: 'true');
  }

  /// Verify a PIN attempt against the stored hash. Returns true if correct.
  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: _keyPinHash);
    if (stored == null) return false;
    return stored == _hashPin(pin);
  }

  /// Remove the stored PIN and disable PIN lock
  Future<void> clearPin() async {
    await _storage.delete(key: _keyPinHash);
    await _storage.write(key: _keyPinEnabled, value: 'false');
    await _storage.write(key: _keyBiometricEnabled, value: 'false');
  }

  // ─── PIN enabled flag ─────────────────────────────────────────────────────

  Future<bool> isPinEnabled() async {
    final val = await _storage.read(key: _keyPinEnabled);
    return val == 'true';
  }

  Future<void> setPinEnabled(bool enabled) async {
    await _storage.write(key: _keyPinEnabled, value: enabled ? 'true' : 'false');
  }

  // ─── Biometric ────────────────────────────────────────────────────────────

  /// Whether the device supports and has enrolled biometrics
  Future<bool> isBiometricAvailable() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!isAvailable || !isDeviceSupported) return false;
      final biometrics = await _localAuth.getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Attempt biometric authentication
  Future<BiometricResult> authenticateBiometric() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access MY Listener',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      return authenticated ? BiometricResult.success : BiometricResult.failed;
    } on PlatformException catch (e) {
      debugPrint('Biometric error: ${e.code} — ${e.message}');
      return switch (e.code) {
        auth_error.notAvailable => BiometricResult.notAvailable,
        auth_error.notEnrolled => BiometricResult.notEnrolled,
        auth_error.lockedOut || auth_error.permanentlyLockedOut => BiometricResult.error,
        _ => BiometricResult.cancelled,
      };
    } catch (_) {
      return BiometricResult.error;
    }
  }

  Future<bool> isBiometricEnabled() async {
    final val = await _storage.read(key: _keyBiometricEnabled);
    return val == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _keyBiometricEnabled, value: enabled ? 'true' : 'false');
  }

  // ─── Auto-lock ────────────────────────────────────────────────────────────

  /// Seconds until auto-lock. null = never lock automatically.
  Future<int?> getAutoLockSeconds() async {
    final val = await _storage.read(key: _keyAutoLockSeconds);
    if (val == null || val == 'never') return null;
    return int.tryParse(val);
  }

  Future<void> setAutoLockSeconds(int? seconds) async {
    await _storage.write(
      key: _keyAutoLockSeconds,
      value: seconds == null ? 'never' : '$seconds',
    );
  }

  // ─── Full settings read ───────────────────────────────────────────────────

  Future<SecuritySettings> loadSettings() async {
    try {
      return SecuritySettings(
        isPinEnabled: await isPinEnabled(),
        hasPinSet: await hasPinSet(),
        isBiometricEnabled: await isBiometricEnabled(),
        isBiometricAvailable: await isBiometricAvailable(),
        autoLockSeconds: await getAutoLockSeconds(),
      );
    } catch (e, stackTrace) {
      debugPrint('SecurityService loadSettings error: $e\n$stackTrace');
      return SecuritySettings.defaults;
    }
  }
}

/// Snapshot of all security settings — used by the provider
class SecuritySettings {
  const SecuritySettings({
    required this.isPinEnabled,
    required this.hasPinSet,
    required this.isBiometricEnabled,
    required this.isBiometricAvailable,
    required this.autoLockSeconds,
  });

  final bool isPinEnabled;
  final bool hasPinSet;
  final bool isBiometricEnabled;
  final bool isBiometricAvailable;
  /// null = never auto-lock
  final int? autoLockSeconds;

  /// Human-readable auto-lock label
  String get autoLockLabel {
    if (autoLockSeconds == null) return 'Never';
    if (autoLockSeconds == 0) return 'Immediately';
    if (autoLockSeconds! < 60) return '${autoLockSeconds}s';
    final mins = autoLockSeconds! ~/ 60;
    return 'After $mins ${mins == 1 ? 'minute' : 'minutes'}';
  }

  SecuritySettings copyWith({
    bool? isPinEnabled,
    bool? hasPinSet,
    bool? isBiometricEnabled,
    bool? isBiometricAvailable,
    int? autoLockSeconds,
    bool clearAutoLock = false,
  }) {
    return SecuritySettings(
      isPinEnabled: isPinEnabled ?? this.isPinEnabled,
      hasPinSet: hasPinSet ?? this.hasPinSet,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isBiometricAvailable: isBiometricAvailable ?? this.isBiometricAvailable,
      autoLockSeconds: clearAutoLock ? null : (autoLockSeconds ?? this.autoLockSeconds),
    );
  }

  static const SecuritySettings defaults = SecuritySettings(
    isPinEnabled: false,
    hasPinSet: false,
    isBiometricEnabled: false,
    isBiometricAvailable: false,
    autoLockSeconds: null,
  );
}
