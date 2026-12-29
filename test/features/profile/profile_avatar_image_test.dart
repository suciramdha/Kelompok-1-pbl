import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/profile/domain/entities/profile_avatar_image.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';

import '../../helpers/auth_fakes.dart';

void main() {
  const userId = '11111111-2222-4333-8444-555555555555';
  const otherId = '99999999-8888-4777-a666-555555555555';

  test('validasi foto profil dari magic bytes dan batas 2 MB', () {
    final jpeg = ProfileAvatarImageDraft.validated(
      Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 0]),
    );
    final png = ProfileAvatarImageDraft.validated(
      Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    );
    final webp = ProfileAvatarImageDraft.validated(
      Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, //
        0x57, 0x45, 0x42, 0x50,
      ]),
    );

    expect(jpeg.contentType, 'image/jpeg');
    expect(jpeg.extension, 'jpg');
    expect(png.contentType, 'image/png');
    expect(png.extension, 'png');
    expect(webp.contentType, 'image/webp');
    expect(webp.extension, 'webp');

    expect(
      () => ProfileAvatarImageDraft.validated(
        Uint8List.fromList(utf8.encode('bukan gambar')),
      ),
      throwsA(isA<ProfileAvatarImageValidationException>()),
    );
    expect(
      () => ProfileAvatarImageDraft.validated(Uint8List(0)),
      throwsA(isA<ProfileAvatarImageValidationException>()),
    );
    final oversized = Uint8List(profileAvatarMaxBytes + 1)
      ..setAll(0, [0xff, 0xd8, 0xff]);
    expect(
      () => ProfileAvatarImageDraft.validated(oversized),
      throwsA(isA<ProfileAvatarImageValidationException>()),
    );
  });

  test('path foto profil di folder pengguna dengan UUID v4', () {
    final path = profileAvatarImageStoragePath(userId, 'png');

    expect(path, startsWith('avatars/$userId/'));
    expect(path, endsWith('.png'));
    expect(isProfileAvatarImageStoragePath(path, userId: userId), isTrue);
    expect(isProfileAvatarImageStoragePath(path, userId: otherId), isFalse);
    expect(
      isProfileAvatarImageStoragePath(
        'avatars/$userId/foto-asli.png',
        userId: userId,
      ),
      isFalse,
    );
    expect(
      () => profileAvatarImageStoragePath(userId, 'gif'),
      throwsA(isA<ProfileAvatarImageValidationException>()),
    );
    expect(
      () => profileAvatarImageStoragePath('../$userId', 'png'),
      throwsA(isA<ProfileAvatarImageValidationException>()),
    );
  });

  test('path dari URL hanya bucket profil milik pengguna sendiri', () {
    final path = profileAvatarImageStoragePath(userId, 'jpg');
    final url =
        'https://storage.example.test/storage/v1/object/public/'
        '$profileAvatarBucket/$path';

    expect(profileAvatarImagePathFromUrl(url, userId: userId), path);
    expect(profileAvatarImagePathFromUrl(url, userId: otherId), isNull);
    expect(
      profileAvatarImagePathFromUrl(
        'https://storage.example.test/storage/v1/object/public/'
        'menu-images/menus/00000000-0000-4000-8000-000000000001.jpg',
        userId: userId,
      ),
      isNull,
    );
    expect(
      profileAvatarImagePathFromUrl(
        'https://example.com/avatar.jpg',
        userId: userId,
      ),
      isNull,
    );
    expect(profileAvatarImagePathFromUrl(null, userId: userId), isNull);
    expect(profileAvatarImagePathFromUrl('', userId: userId), isNull);
  });

  test('sumber picker web selalu galeri, Android mempertahankan pilihan', () {
    expect(
      resolveProfileAvatarImageSource(
        ProfileAvatarImageSource.camera,
        isWeb: true,
      ),
      ProfileAvatarImageSource.gallery,
    );
    expect(
      resolveProfileAvatarImageSource(
        ProfileAvatarImageSource.gallery,
        isWeb: true,
      ),
      ProfileAvatarImageSource.gallery,
    );
    expect(
      resolveProfileAvatarImageSource(
        ProfileAvatarImageSource.camera,
        isWeb: false,
      ),
      ProfileAvatarImageSource.camera,
    );
  });

  test('username dinormalisasi tanpa @', () {
    expect(normalizeProfileUsername('habibir'), 'habibir');
    expect(normalizeProfileUsername('@habibir'), 'habibir');
    expect(normalizeProfileUsername('  @habibir  '), 'habibir');
  });

  group('repository foto profil (fake meniru Supabase)', () {
    const oldPath = 'avatars/$userId/00000000-0000-4000-8000-000000000009.png';
    const oldUrl =
        'https://storage.example.test/storage/v1/object/public/'
        '$profileAvatarBucket/$oldPath';

    FakeProfileRepository repoWithAvatar() => FakeProfileRepository(
      profiles: {
        userId: UserProfile(
          id: userId,
          role: UserRole.user,
          createdAt: DateTime.utc(2026, 1, 1),
          fullName: 'Habib',
          username: 'habibir',
          phone: '081234567890',
          avatarUrl: oldUrl,
        ),
      },
    );

    ProfileAvatarImageDraft draft() => ProfileAvatarImageDraft.validated(
      Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    );

    test('ganti foto mengupload baru lalu menghapus lama', () async {
      final repo = repoWithAvatar();
      final updated = await repo.updateProfile(
        userId: userId,
        fullName: 'Habib',
        username: '@habibir',
        phone: '081234567890',
        avatarDraft: draft(),
      );

      expect(updated.username, 'habibir');
      expect(updated.avatarUrl, contains('/$profileAvatarBucket/avatars/'));
      expect(updated.avatarUrl, isNot(oldUrl));
      expect(repo.uploadedAvatarPaths, hasLength(1));
      expect(repo.deletedAvatarPaths, [oldPath]);
    });

    test('update gagal menghapus file baru dan mempertahankan lama', () async {
      final repo = repoWithAvatar()..failNextProfileUpdate = true;

      await expectLater(
        repo.updateProfile(
          userId: userId,
          fullName: 'Habib',
          username: 'habibir',
          phone: '081234567890',
          avatarDraft: draft(),
        ),
        throwsA(isA<NetworkFailure>()),
      );

      expect(repo.uploadedAvatarPaths, hasLength(1));
      expect(repo.deletedAvatarPaths, repo.uploadedAvatarPaths);
      expect(repo.profiles[userId]?.avatarUrl, oldUrl);
    });

    test('tanpa draft/hapus avatarUrl dipertahankan', () async {
      final repo = repoWithAvatar();
      final updated = await repo.updateProfile(
        userId: userId,
        fullName: 'Habib Baru',
        username: 'habibir',
        phone: '081234567890',
      );

      expect(updated.avatarUrl, oldUrl);
      expect(repo.uploadedAvatarPaths, isEmpty);
      expect(repo.deletedAvatarPaths, isEmpty);
    });
  });
}
