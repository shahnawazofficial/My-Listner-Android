import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/data/repositories/auth_repository_impl.dart';
import 'package:my_listener/domain/entities/user_entity.dart';
import 'package:my_listener/domain/repositories/auth_repository.dart';

// ─── Auth State ───────────────────────────────────────────────────────────────

sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final UserEntity user;
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthError extends AuthState {
  const AuthError(this.message);
  final String message;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repository) : super(const AuthInitial());

  final AuthRepository _repository;

  Future<void> checkAuthStatus() async {
    state = const AuthLoading();
    final loggedIn = await _repository.isLoggedIn();
    if (loggedIn) {
      final user = await _repository.getCurrentUser();
      state = user != null ? AuthAuthenticated(user) : const AuthUnauthenticated();
    } else {
      state = const AuthUnauthenticated();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = const AuthLoading();
    try {
      final user = await _repository.login(email: email, password: password);
      if (user != null) {
        state = AuthAuthenticated(user);
        return true;
      } else {
        state = const AuthError('Invalid email or password.');
        return false;
      }
    } catch (e) {
      state = AuthError(e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AuthLoading();
    try {
      final user = await _repository.register(name: name, email: email, password: password);
      state = AuthAuthenticated(user);
      return true;
    } catch (e) {
      state = AuthError(e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthLoading();
    try {
      final success = await _repository.signInWithGoogle();
      if (success) {
        final user = await _repository.getCurrentUser();
        if (user != null) {
          state = AuthAuthenticated(user);
          return true;
        }
      }
      state = const AuthUnauthenticated();
      return false;
    } catch (e) {
      state = AuthError(e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthUnauthenticated();
  }

  void clearError() {
    if (state is AuthError) state = const AuthUnauthenticated();
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});
