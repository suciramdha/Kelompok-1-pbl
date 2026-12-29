import '../../../auth/domain/entities/user_role.dart';

/// Baris `profiles` milik pengguna. Email tidak ada di sini; dibaca dari sesi.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.role,
    required this.createdAt,
    this.fullName,
    this.username,
    this.phone,
    this.avatarUrl,
  });

  final String id;
  final UserRole role;
  final DateTime createdAt;
  final String? fullName;
  final String? username;
  final String? phone;
  final String? avatarUrl;
}

/// Username tersimpan tanpa tanda `@`.
///
/// Pengguna boleh mengetik `habibir` atau `@habibir`; keduanya dinormalisasi
/// ke bentuk yang sama sebelum disimpan dan saat disinkronkan ke form,
/// supaya kolom `username` yang unik tidak menyimpan dua ejaan satu nama.
String normalizeProfileUsername(String value) {
  final trimmed = value.trim();
  return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
}
