import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureLocalStorage extends LocalStorage {
  const SecureLocalStorage();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() async {
    try {
      return await const FlutterSecureStorage().read(key: supabasePersistSessionKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> hasAccessToken() async {
    try {
      return await const FlutterSecureStorage().containsKey(key: supabasePersistSessionKey);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> persistSession(String value) async {
    try {
      await const FlutterSecureStorage().write(key: supabasePersistSessionKey, value: value);
    } catch (_) {
      // Fail gracefully offline/unsupported
    }
  }

  @override
  Future<void> removePersistedSession() async {
    try {
      await const FlutterSecureStorage().delete(key: supabasePersistSessionKey);
    } catch (_) {
      // Fail gracefully
    }
  }
}
