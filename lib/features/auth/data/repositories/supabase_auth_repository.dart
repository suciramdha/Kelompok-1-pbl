import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  @override
  AuthIdentity? get currentUser => _toUser(supabaseClient.auth.currentUser);

  @override
  Stream<AuthIdentity?> authStateChanges() {
    return supabaseClient.auth.onAuthStateChange.map(
      (state) => _toUser(state.session?.user),
    );
  }

  @override
  Future<AuthIdentity> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final response = await _guard(
      () => supabaseClient.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      ),
    );
    final user = _toUser(response.user);
    if (user == null) throw const AuthenticationFailed();
    return user;
  }

  @override
  Future<AuthIdentity?> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final response = await _guard(
      () => supabaseClient.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          if (fullName != null && fullName.trim().isNotEmpty)
            'full_name': fullName.trim(),
        },
      ),
    );
    return _toUser(response.user);
  }

  @override
  Future<void> signOut() => _guard(() => supabaseClient.auth.signOut());

  AuthIdentity? _toUser(User? user) {
    if (user == null) return null;
    return AuthIdentity(id: user.id, email: user.email);
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException catch (error) {
      throw _mapAuthException(error);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const NetworkFailure();
    }
  }

  AppFailure _mapAuthException(AuthException error) {
    return switch (error.code) {
      'invalid_credentials' => const AuthenticationFailed(),
      'email_not_confirmed' => const EmailNotConfirmed(),
      'user_already_exists' || 'email_exists' => const AccountExists(),
      'weak_password' || 'validation_failed' => const ValidationFailed(),
      _ => const UnknownFailure(),
    };
  }
}
