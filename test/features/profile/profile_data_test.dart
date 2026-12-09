import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';
import 'package:lokuak/features/profile/presentation/models/profile_data.dart';

void main() {
  final createdAt = DateTime.utc(2026, 3, 9, 10);

  test('memetakan profil DB dan email sesi ke view model', () {
    final data = ProfileData.fromProfile(
      UserProfile(
        id: 'uuid-123',
        role: UserRole.user,
        createdAt: createdAt,
        fullName: 'Siti Rahmawati',
        username: '@siti.rahmawati',
        phone: '081234567890',
        avatarUrl: 'https://example.com/avatar.jpg',
      ),
      email: 'siti@lokuak.id',
    );

    expect(data.name, 'Siti Rahmawati');
    expect(data.email, 'siti@lokuak.id');
    expect(data.phone, '081234567890');
    expect(data.userId, 'uuid-123');
    expect(data.username, '@siti.rahmawati');
    expect(data.avatarUrl, 'https://example.com/avatar.jpg');
    expect(data.avatarSeed, 'siti.rahmawati');
    expect(data.memberSince, 'Maret 2026');
    expect(data.favoriteCount, 0);
    expect(data.supportCount, 0);
  });

  test('profil kosong memakai fallback tanpa mengarang data', () {
    final data = ProfileData.fromProfile(
      UserProfile(id: 'uuid-456', role: UserRole.user, createdAt: createdAt),
    );

    expect(data.name, 'Pengguna Lokuak');
    expect(data.email, '');
    expect(data.username, '');
    expect(data.avatarUrl, isNull);
    expect(data.avatarSeed, 'uuid-456');
    expect(data.favoriteSummary, 'Belum ada menu favorit');
  });

  test('format tanggal bergabung memakai nama bulan Indonesia', () {
    expect(formatMemberSince(DateTime(2025, 12, 31)), 'Desember 2025');
    expect(formatMemberSince(DateTime(2026, 1, 1)), 'Januari 2026');
  });
}
