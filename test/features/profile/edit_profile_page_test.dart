import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/router/app_routes.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/ui/app_button.dart';
import 'package:lokuak/core/ui/app_text_field.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/profile/domain/entities/profile_avatar_image.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';
import 'package:lokuak/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:lokuak/features/profile/presentation/providers/profile_avatar_picker_provider.dart';

import '../../helpers/auth_fakes.dart';
import '../../helpers/test_fonts.dart';

/// PNG 1x1 sah agar pratinjau bytes benar-benar bisa didekode.
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

const _storedAvatarPath =
    'avatars/uuid-user/00000000-0000-4000-8000-000000000009.png';
const _storedAvatarUrl =
    'https://storage.example.test/storage/v1/object/public/'
    'profile-images/$_storedAvatarPath';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpEditProfilePage(
    WidgetTester tester, {
    required FakeProfileRepository profiles,
    ProfileAvatarImagePicker? avatarPicker,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: AppRoutes.profileEdit,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => const Scaffold(body: Text('Halaman Profil')),
        ),
        GoRoute(
          path: AppRoutes.profileEdit,
          builder: (_, _) => const EditProfilePage(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseConfiguredProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(
              current: const AuthIdentity(
                id: 'uuid-user',
                email: 'siti@lokuak.id',
              ),
            ),
          ),
          profileRepositoryProvider.overrideWithValue(profiles),
          if (avatarPicker != null)
            profileAvatarImagePickerProvider.overrideWithValue(avatarPicker),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  FakeProfileRepository filledProfiles({String? avatarUrl}) =>
      FakeProfileRepository(
        profiles: {
          'uuid-user': UserProfile(
            id: 'uuid-user',
            role: UserRole.user,
            createdAt: DateTime.utc(2026, 3, 12),
            fullName: 'Siti Rahmawati',
            username: '@siti.rahmawati',
            phone: '0812-3456-7890',
            avatarUrl: avatarUrl,
          ),
        },
      );

  testWidgets('field terisi dari profiles dan email tidak bisa diubah', (
    tester,
  ) async {
    await pumpEditProfilePage(tester, profiles: filledProfiles());

    final fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
    final email = fields.firstWhere((field) => field.label == 'Alamat Email');
    final username = fields.firstWhere((field) => field.label == 'Username');

    expect(email.readOnly, isTrue);
    expect(email.controller.text, 'siti@lokuak.id');
    // Username lama ber-@ disinkronkan ke form tanpa @.
    expect(username.controller.text, 'siti.rahmawati');
    expect(find.text('Siti Rahmawati'), findsWidgets);
    expect(find.text('0812-3456-7890'), findsOneWidget);
    // Tanpa foto tersimpan tampil inisial, bukan foto stok.
    expect(find.text('SR'), findsOneWidget);
  });

  testWidgets('placeholder jelas, tanpa badge menyesatkan dan ikon @', (
    tester,
  ) async {
    final profiles = FakeProfileRepository(
      profiles: {
        'uuid-user': UserProfile(
          id: 'uuid-user',
          role: UserRole.user,
          createdAt: DateTime.utc(2026, 3, 12),
          fullName: 'Akun Uji',
        ),
      },
    );
    await pumpEditProfilePage(tester, profiles: profiles);

    expect(find.text('usernamekamu'), findsOneWidget);
    expect(find.text('08xxxxxxxxxx'), findsOneWidget);
    expect(find.text('Tersedia'), findsNothing);
    expect(find.text('Terverifikasi'), findsNothing);
    expect(find.byIcon(Icons.alternate_email_rounded), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.pumpAndSettle();
    expect(find.text('Nama lengkap kamu'), findsOneWidget);
  });

  testWidgets('error profil baru tampil sesudah Simpan pertama', (
    tester,
  ) async {
    final profiles = FakeProfileRepository(
      profiles: {
        'uuid-user': UserProfile(
          id: 'uuid-user',
          role: UserRole.user,
          createdAt: DateTime.utc(2026, 3, 12),
          fullName: 'Akun Uji',
        ),
      },
    );
    await pumpEditProfilePage(tester, profiles: profiles);

    await tester.enterText(find.byType(TextFormField).at(1), '@1');
    await tester.pumpAndSettle();
    expect(find.textContaining('Username 3-20'), findsNothing);
    await tester.tap(find.widgetWithText(AppButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Username 3-20 karakter: huruf, angka, titik, atau underscore. '
        'Tanda @ di awal boleh, tidak wajib.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nomor handphone tidak valid.'), findsOneWidget);
  });

  testWidgets('simpan username ber-@ dinormalisasi tanpa @', (tester) async {
    final profiles = filledProfiles();
    await pumpEditProfilePage(tester, profiles: profiles);

    final formFields = find.byType(TextFormField);
    await tester.enterText(formFields.at(0), 'Siti Baru');
    await tester.enterText(formFields.at(1), '@siti.baru');
    await tester.enterText(formFields.at(2), '0813-1111-2222');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppButton, 'Simpan'));
    await tester.pumpAndSettle();

    final saved = profiles.profiles['uuid-user'];
    expect(saved?.fullName, 'Siti Baru');
    expect(saved?.username, 'siti.baru');
    expect(saved?.phone, '0813-1111-2222');
    expect(find.text('Halaman Profil'), findsOneWidget);
  });

  testWidgets('username langsung tanpa @ valid dan tersimpan', (tester) async {
    final profiles = filledProfiles();
    await pumpEditProfilePage(tester, profiles: profiles);

    await tester.enterText(find.byType(TextFormField).at(1), 'habibir');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(profiles.profiles['uuid-user']?.username, 'habibir');
    expect(find.text('Halaman Profil'), findsOneWidget);
  });

  testWidgets('pilih foto menampilkan pratinjau lalu simpan mengupload', (
    tester,
  ) async {
    final profiles = filledProfiles();
    ProfileAvatarImageSource? pickedSource;
    await pumpEditProfilePage(
      tester,
      profiles: profiles,
      avatarPicker: (source) async {
        pickedSource = source;
        return ProfileAvatarImageDraft.validated(_pngBytes);
      },
    );
    expect(find.text('SR'), findsOneWidget);

    await tester.tap(find.text('Ubah Foto Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih dari galeri'), findsOneWidget);
    expect(find.text('Ambil foto'), findsOneWidget);
    // Belum ada foto, jadi tidak ada aksi hapus.
    expect(find.text('Hapus foto'), findsNothing);

    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    expect(pickedSource, ProfileAvatarImageSource.gallery);
    final preview = tester.widget<Image>(find.byType(Image));
    expect(preview.image, isA<MemoryImage>());
    expect(find.text('SR'), findsNothing);

    await tester.tap(find.widgetWithText(AppButton, 'Simpan'));
    await tester.pumpAndSettle();

    final saved = profiles.profiles['uuid-user'];
    expect(
      saved?.avatarUrl,
      contains('/$profileAvatarBucket/avatars/uuid-user/'),
    );
    expect(profiles.uploadedAvatarPaths, hasLength(1));
    expect(profiles.deletedAvatarPaths, isEmpty);
    expect(find.text('Halaman Profil'), findsOneWidget);
  });

  testWidgets('hapus foto kembali ke inisial dan simpan menghapus file', (
    tester,
  ) async {
    final profiles = filledProfiles(avatarUrl: _storedAvatarUrl);
    await pumpEditProfilePage(tester, profiles: profiles);

    await tester.tap(find.text('Ubah Foto Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus foto'), findsOneWidget);
    await tester.tap(find.text('Hapus foto'));
    await tester.pumpAndSettle();

    expect(find.text('SR'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(profiles.profiles['uuid-user']?.avatarUrl, isNull);
    expect(profiles.uploadedAvatarPaths, isEmpty);
    expect(profiles.deletedAvatarPaths, [_storedAvatarPath]);
    expect(find.text('Halaman Profil'), findsOneWidget);
  });

  testWidgets('simpan tanpa ganti foto mempertahankan avatarUrl', (
    tester,
  ) async {
    final profiles = filledProfiles(avatarUrl: _storedAvatarUrl);
    await pumpEditProfilePage(tester, profiles: profiles);

    await tester.enterText(find.byType(TextFormField).at(0), 'Siti Baru');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(profiles.profiles['uuid-user']?.avatarUrl, _storedAvatarUrl);
    expect(profiles.uploadedAvatarPaths, isEmpty);
    expect(profiles.deletedAvatarPaths, isEmpty);
  });
}
