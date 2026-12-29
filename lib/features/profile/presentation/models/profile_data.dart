import '../../domain/entities/user_profile.dart';

/// View model UI profil pengguna. Nilai berasal dari `profiles` + sesi auth.
class ProfileData {
  const ProfileData({
    required this.name,
    required this.username,
    required this.phone,
    required this.email,
    required this.userId,
    required this.memberSince,
    required this.favoriteSummary,
    required this.supportCount,
    required this.favoriteCount,
    this.avatarUrl,
  });

  /// Memetakan baris `profiles` ke tampilan. Email selalu dari sesi auth.
  factory ProfileData.fromProfile(UserProfile profile, {String? email}) {
    // Username lama yang tersimpan dengan @ ditampilkan tanpa @, sama
    // dengan bentuk yang akan disimpan lagi.
    final username = normalizeProfileUsername(profile.username ?? '');
    final name = profile.fullName?.trim() ?? '';

    return ProfileData(
      name: name.isEmpty ? 'Pengguna Lokuak' : name,
      username: username,
      phone: profile.phone?.trim() ?? '',
      email: email?.trim() ?? '',
      userId: profile.id,
      memberSince: formatMemberSince(profile.createdAt),
      favoriteSummary: 'Belum ada menu favorit',
      supportCount: 0,
      favoriteCount: 0,
      avatarUrl: profile.avatarUrl,
    );
  }

  final String name;
  final String username;
  final String phone;
  final String email;
  final String userId;
  final String memberSince;
  final String favoriteSummary;
  final int supportCount;
  final int favoriteCount;
  final String? avatarUrl;

  ProfileData copyWith({
    String? name,
    String? username,
    String? phone,
    String? email,
    String? userId,
    String? memberSince,
    String? favoriteSummary,
    int? supportCount,
    int? favoriteCount,
    String? avatarUrl,
  }) {
    return ProfileData(
      name: name ?? this.name,
      username: username ?? this.username,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      userId: userId ?? this.userId,
      memberSince: memberSince ?? this.memberSince,
      favoriteSummary: favoriteSummary ?? this.favoriteSummary,
      supportCount: supportCount ?? this.supportCount,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Format tanggal bergabung yang dipakai layar profil, mis. "Maret 2023".
String formatMemberSince(DateTime date) {
  final local = date.toLocal();
  return '${_monthNames[local.month - 1]} ${local.year}';
}
