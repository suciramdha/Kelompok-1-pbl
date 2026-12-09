import '../entities/auth_session.dart';

/// Akses Supabase Auth. Tidak menyentuh `profiles`; role dimuat terpisah.
abstract interface class AuthRepository {
  /// Sesi yang tersimpan di perangkat, bila ada.
  AuthIdentity? get currentUser;

  /// Perubahan sesi (login, logout, refresh token).
  Stream<AuthIdentity?> authStateChanges();

  Future<AuthIdentity> signInWithPassword({
    required String email,
    required String password,
  });

  /// Mengembalikan `null` bila akun dibuat tetapi sesi belum aktif karena
  /// konfirmasi email masih menyala di project Supabase.
  Future<AuthIdentity?> signUp({
    required String email,
    required String password,
    String? fullName,
  });

  Future<void> signOut();
}
