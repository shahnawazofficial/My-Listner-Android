import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:my_listener/core/constants/app_constants.dart';
import 'package:my_listener/data/database/app_database.dart';
import 'package:my_listener/data/database/database_provider.dart';
import 'package:my_listener/domain/entities/user_entity.dart';
import 'package:my_listener/domain/repositories/auth_repository.dart';
import 'package:my_listener/core/services/supabase_service.dart';
import 'package:my_listener/core/services/sync_service.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._db, this._prefs, this._supabaseService, this._ref);

  final AppDatabase _db;
  final SharedPreferences _prefs;
  final SupabaseService _supabaseService;
  final Ref _ref;

  @override
  Future<UserEntity?> login({required String email, required String password}) async {
    final user = await _supabaseService.login(email: email, password: password);
    if (user == null) return null;
    await _persistSession(user);
    
    // Account linking: Trigger background synchronization for any offline/guest data
    _ref.read(syncServiceProvider).triggerSync();
    
    return _mapToEntity(user);
  }

  @override
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await _supabaseService.signUp(
      email: email,
      password: password,
      name: name,
    );
    if (user == null) throw Exception('Failed to create account.');
    await _persistSession(user);

    // Account linking: Trigger background synchronization for any offline/guest data
    _ref.read(syncServiceProvider).triggerSync();

    return _mapToEntity(user);
  }

  @override
  Future<bool> signInWithGoogle() async {
    final success = await _supabaseService.signInWithGoogle();
    if (success) {
      final user = _supabaseService.currentUser;
      if (user != null) {
        await _persistSession(user);
      }
      _ref.read(syncServiceProvider).triggerSync();
    }
    return success;
  }

  @override
  Future<void> logout() async {
    await _supabaseService.logout();
    await _prefs.setBool(AppConstants.keyLoggedIn, false);
    await _prefs.remove(AppConstants.keyUserId);
    await _prefs.remove(AppConstants.keyUserName);
    await _prefs.remove(AppConstants.keyUserEmail);
    await _prefs.setBool('guest_mode', false);
  }

  @override
  Future<bool> isLoggedIn() async {
    return await _supabaseService.isLoggedIn();
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final user = _supabaseService.currentUser;
    if (user == null) return null;
    return _mapToEntity(user);
  }

  Future<void> _persistSession(sb.User user) async {
    await _prefs.setBool(AppConstants.keyLoggedIn, true);
    await _prefs.setString(AppConstants.keyUserEmail, user.email ?? '');
    await _prefs.setString(AppConstants.keyUserName, user.userMetadata?['name'] ?? '');
    await _prefs.setBool('guest_mode', false);
  }

  UserEntity _mapToEntity(sb.User user) => UserEntity(
        id: user.id.hashCode,
        name: user.userMetadata?['name'] ?? '',
        email: user.email ?? '',
        createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      );
}

// ─── Providers ────────────────────────────────────────────────────────────────

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
    ref.watch(supabaseServiceProvider),
    ref,
  );
});
