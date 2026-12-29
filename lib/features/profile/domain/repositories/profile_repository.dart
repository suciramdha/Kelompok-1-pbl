import '../entities/profile_avatar_image.dart';
import '../entities/user_profile.dart';

/// Akses tabel `profiles`. Email selalu berasal dari sesi auth, bukan tabel ini.
abstract interface class ProfileRepository {
  /// `null` bila baris profil belum dibuat (mis. trigger gagal).
  Future<UserProfile?> fetchProfile(String userId);

  /// Menyimpan data diri beserta perubahan foto profil.
  ///
  /// Username dinormalisasi tanpa `@` sebelum disimpan. [avatarDraft]
  /// mengupload foto baru lalu menunjuk `avatar_url` ke file itu dan
  /// menghapus file lama milik bucket foto profil; [removeAvatar]
  /// mengosongkan `avatar_url` dan menghapus file lama. Tanpa keduanya,
  /// `avatar_url` yang sudah ada dipertahankan apa adanya.
  Future<UserProfile> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String phone,
    ProfileAvatarImageDraft? avatarDraft,
    bool removeAvatar = false,
  });

  Future<UserProfile> updatePhone({
    required String userId,
    required String phone,
  });
}
