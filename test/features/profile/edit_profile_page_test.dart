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
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';
import 'package:lokuak/features/profile/presentation/pages/edit_profile_page.dart';

import '../../helpers/auth_fakes.dart';
import '../../helpers/test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpEditProfilePage(
    WidgetTester tester, {
    required FakeProfileRepository profiles,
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
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  FakeProfileRepository filledProfiles() => FakeProfileRepository(
    profiles: {
      'uuid-user': UserProfile(
        id: 'uuid-user',
        role: UserRole.user,
        createdAt: DateTime.utc(2026, 3, 12),
        fullName: 'Siti Rahmawati',
        username: '@siti.rahmawati',
        phone: '0812-3456-7890',
      ),
    },
  );

  testWidgets('field terisi dari profiles dan email tidak bisa diubah', (
    tester,
  ) async {
    await pumpEditProfilePage(tester, profiles: filledProfiles());

    final fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
    final email = fields.firstWhere((field) => field.label == 'Alamat Email');

    expect(email.readOnly, isTrue);
    expect(email.controller.text, 'siti@lokuak.id');
    expect(find.text('Siti Rahmawati'), findsWidgets);
    expect(find.text('0812-3456-7890'), findsOneWidget);
  });

  testWidgets('validasi username tidak memunculkan error nomor handphone', (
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

    expect(find.text('Username diawali @ dan 3–20 karakter.'), findsOneWidget);
    expect(find.text('Nomor handphone tidak valid.'), findsNothing);
  });

  testWidgets('simpan perubahan menulis ke repository dan kembali', (
    tester,
  ) async {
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
    expect(saved?.username, '@siti.baru');
    expect(saved?.phone, '0813-1111-2222');
    expect(find.text('Halaman Profil'), findsOneWidget);
  });
}
