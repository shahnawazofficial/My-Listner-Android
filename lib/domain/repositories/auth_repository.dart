import 'package:my_listener/domain/entities/user_entity.dart';

/// Contract for auth repository
abstract class AuthRepository {
  Future<UserEntity?> login({required String email, required String password});
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
  });
  Future<bool> signInWithGoogle();
  Future<void> logout();
  Future<bool> isLoggedIn();
  Future<UserEntity?> getCurrentUser();
}
