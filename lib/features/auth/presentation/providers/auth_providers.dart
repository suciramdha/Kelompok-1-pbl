import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/supabase/supabase_client.dart';
import '../../../profile/data/repositories/supabase_profile_repository.dart';
import '../../../profile/domain/repositories/profile_repository.dart';
import '../../data/repositories/supabase_auth_repository.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);

/// Dipisah agar test bisa memakai repository palsu tanpa client Supabase.
final supabaseConfiguredProvider = Provider<bool>(
  (ref) => SupabaseConfig.isConfigured,
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(),
);

/// Sesi auth + role nyata dari `profiles`. `null` berarti belum login.
class AuthController extends AsyncNotifier<AuthSession?> {
  @override
  Future<AuthSession?> build() async {
    if (!ref.watch(supabaseConfiguredProvider)) return null;

    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.authStateChanges().listen((user) {
      unawaited(_sync(user));
    });
    ref.onDispose(subscription.cancel);

    return _resolve(repository.currentUser);
  }

  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .signInWithPassword(email: email, password: password);
    state = AsyncData(await _resolve(user));
  }

  Future<void> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final user = await ref
        .read(authRepositoryProvider)
        .signUp(email: email, password: password, fullName: fullName);
    if (user == null) {
      throw const EmailNotConfirmed();
    }
    state = AsyncData(await _resolve(user));
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }

  Future<AuthSession?> _resolve(AuthIdentity? user) async {
    if (user == null) return null;
    final profile = await ref
        .read(profileRepositoryProvider)
        .fetchProfile(user.id);
    return AuthSession(
      id: user.id,
      email: user.email,
      role: profile?.role ?? UserRole.user,
    );
  }

  Future<void> _sync(AuthIdentity? user) async {
    try {
      final session = await _resolve(user);
      if (!ref.mounted) return;
      state = AsyncData(session);
    } on AppFailure catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);

/// Sesi aktif untuk redirect router dan guard aksi.
final sessionProvider = Provider<AuthSession?>(
  (ref) => ref.watch(authControllerProvider).value,
);
