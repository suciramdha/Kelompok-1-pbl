import '../entities/user_profile.dart';

/// Akses tabel `profiles`. Email selalu berasal dari sesi auth, bukan tabel ini.
abstract interface class ProfileRepository {
  /// `null` bila baris profil belum dibuat (mis. trigger gagal).
  Future<UserProfile?> fetchProfile(String userId);

  Future<UserProfile> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String phone,
    String? avatarUrl,
  });

  Future<UserProfile> updatePhone({
    required String userId,
    required String phone,
  });
}
