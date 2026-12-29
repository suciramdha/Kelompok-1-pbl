import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokuak/app/router/app_routes.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/auth/presentation/pages/login_page.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/profile/domain/entities/user_profile.dart';
import 'package:lokuak/features/profile/presentation/pages/profile_page.dart';

import '../../helpers/auth_fakes.dart';
import '../../helpers/test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpProfilePage(
    WidgetTester tester, {
    required FakeAuthRepository auth,
    required FakeProfileRepository profiles,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => const Scaffold(body: ProfilePage()),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginPage(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseConfiguredProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(auth),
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

  testWidgets('profil menampilkan data dari tabel profiles dan sesi', (
    tester,
  ) async {
    await pumpProfilePage(
      tester,
      auth: FakeAuthRepository(
        current: const AuthIdentity(id: 'uuid-user', email: 'siti@lokuak.id'),
      ),
      profiles: filledProfiles(),
    );

    expect(find.text('Siti Rahmawati'), findsOneWidget);
    // Tanpa avatar_url, header dan ringkasan memakai inisial nama.
    expect(find.text('SR'), findsNWidgets(2));
    expect(find.text('0812-3456-7890'), findsOneWidget);
    expect(find.text('siti@lokuak.id'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining('ID Pengguna: uuid-user'),
      300,
    );
    expect(
      find.text('ID Pengguna: uuid-user • Terdaftar sejak Maret 2026'),
      findsOneWidget,
    );
  });

  testWidgets('tanpa sesi menampilkan empty state dan membuka login', (
    tester,
  ) async {
    await pumpProfilePage(
      tester,
      auth: FakeAuthRepository(),
      profiles: FakeProfileRepository(),
    );

    expect(find.text('Masuk untuk melihat profilmu'), findsOneWidget);

    await tester.tap(find.text('Masuk atau Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Seblak Lokuak'), findsOneWidget);
  });

  testWidgets('baris profiles yang hilang menampilkan state error', (
    tester,
  ) async {
    await pumpProfilePage(
      tester,
      auth: FakeAuthRepository(
        current: const AuthIdentity(id: 'uuid-user', email: 'siti@lokuak.id'),
      ),
      profiles: FakeProfileRepository(),
    );

    expect(find.text('Profil gagal dimuat'), findsOneWidget);
  });

  testWidgets(
    'keluar dari akun mengosongkan sesi dan menampilkan empty state',
    (tester) async {
      await pumpProfilePage(
        tester,
        auth: FakeAuthRepository(
          current: const AuthIdentity(id: 'uuid-user', email: 'siti@lokuak.id'),
        ),
        profiles: filledProfiles(),
      );

      await tester.scrollUntilVisible(find.text('Keluar dari Akun'), 300);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar dari Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk untuk melihat profilmu'), findsOneWidget);
      expect(find.text('Kamu telah keluar dari akun.'), findsOneWidget);
    },
  );
}
