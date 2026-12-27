import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/app.dart';
import 'package:lokuak/app/router/app_router.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/kasir/presentation/models/kasir_dashboard_data.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/owner/presentation/providers/owner_providers.dart';

import '../helpers/auth_fakes.dart';
import '../helpers/fake_owner_repository.dart';
import '../helpers/test_fonts.dart';

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  String? userId,
  UserRole? role,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        supabaseConfiguredProvider.overrideWithValue(true),
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            current: userId == null
                ? null
                : AuthIdentity(id: userId, email: '$userId@lokuak.dev'),
          ),
        ),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(
            profiles: userId == null || role == null
                ? const {}
                : {userId: testProfile(userId, role)},
          ),
        ),
        kasirDashboardProvider.overrideWith(
          (ref) => Stream.value(KasirDashboardData.fromOrders(const [])),
        ),
        ownerRepositoryProvider.overrideWithValue(FakeOwnerRepository()),
        ownerOrdersProvider.overrideWith((ref) => Stream.value(const [])),
      ],
      child: const LokuakApp(),
    ),
  );
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(LokuakApp)));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('owner diarahkan ke dashboard owner dan tidak bisa ke shell', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-owner',
      role: UserRole.owner,
    );

    expect(find.text('Ringkasan'), findsWidgets);
    expect(find.byTooltip('Buka menu owner'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);

    container.read(appRouterProvider).go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan'), findsWidgets);
    expect(find.text('Beranda'), findsNothing);

    container.read(appRouterProvider).go('/staff');
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan'), findsWidgets);

    container.read(appRouterProvider).go('/kasir');
    await tester.pumpAndSettle();
    expect(find.text('Kembali ke Owner'), findsOneWidget);
    expect(find.text('Bayar'), findsOneWidget);
  });

  testWidgets('kasir tidak bisa masuk owner', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-kasir',
      role: UserRole.kasir,
    );

    container.read(appRouterProvider).go('/owner/menu');
    await tester.pumpAndSettle();

    expect(find.text('Seblak Lokuak'), findsOneWidget);
    expect(find.byTooltip('Buka menu owner'), findsNothing);
  });

  testWidgets('pelanggan tidak bisa masuk owner', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-user',
      role: UserRole.user,
    );

    container.read(appRouterProvider).go('/owner/reports');
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.byTooltip('Buka menu owner'), findsNothing);
  });

  testWidgets('kasir diarahkan ke dashboard kasir dan tidak bisa ke shell', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-kasir',
      role: UserRole.kasir,
    );

    expect(find.text('Seblak Lokuak'), findsOneWidget);
    expect(find.text('Bayar'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
    // Hero omzet harus di dekat atas, nav kasir di dasar layar: body tidak
    // boleh terjepit oleh bottom nav yang mengembang setinggi layar.
    expect(
      tester.getTopLeft(find.text('TOTAL OMZET PENJUALAN HARI INI')).dy,
      lessThan(500),
    );
    expect(tester.getBottomLeft(find.text('Bayar')).dy, greaterThan(700));

    container.read(appRouterProvider).go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Seblak Lokuak'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
  });

  testWidgets('kasir bisa membuka detail pesanan kasir', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-kasir',
      role: UserRole.kasir,
    );

    container.read(appRouterProvider).go('/kasir/order-123');
    await tester.pumpAndSettle();

    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.text('Pesanan tidak ditemukan'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
    expect(find.text('Seblak Lokuak'), findsNothing);
  });

  testWidgets('pelanggan diarahkan keluar dari detail kasir', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-user',
      role: UserRole.user,
    );

    container.read(appRouterProvider).go('/kasir/order-123');
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Detail Pesanan'), findsNothing);
    expect(find.text('Pesanan tidak ditemukan'), findsNothing);
  });

  testWidgets('pelanggan tetap di shell pelanggan', (tester) async {
    await pumpApp(tester, userId: 'uuid-user', role: UserRole.user);

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Dasbor Staf'), findsNothing);
  });

  testWidgets('guest landing awal menampilkan login tanpa Beranda', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('Masuk ke Seblak Lokuak'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
    // Blok form di tengah ruang di atas switch: logo 48 + jarak 12 di atas judul.
    final gapAboveForm =
        tester.getTopLeft(find.text('Masuk ke Seblak Lokuak')).dy - 60;
    final gapBelowForm =
        tester.getTopLeft(find.text('Belum punya akun?')).dy -
        tester.getBottomLeft(find.text('Lanjutkan dengan Google')).dy;
    expect(gapBelowForm - gapAboveForm, inInclusiveRange(-48, 48));
  });

  testWidgets('guest diarahkan ke login dari rute terlarang', (tester) async {
    final container = await pumpApp(tester);

    for (final path in ['/home', '/cart', '/menu/abc']) {
      container.read(appRouterProvider).go(path);
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Seblak Lokuak'), findsOneWidget, reason: path);
      expect(find.text('Beranda'), findsNothing, reason: path);
    }
  });

  testWidgets('pelanggan di /login diarahkan ke /home', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-user',
      role: UserRole.user,
    );

    container.read(appRouterProvider).go('/login');
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Masuk ke Seblak Lokuak'), findsNothing);
  });

  testWidgets('kasir di /login diarahkan ke dashboard kasir', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-kasir',
      role: UserRole.kasir,
    );

    container.read(appRouterProvider).go('/login');
    await tester.pumpAndSettle();

    expect(find.text('Seblak Lokuak'), findsOneWidget);
    expect(find.text('Bayar'), findsOneWidget);
    expect(find.text('Masuk ke Seblak Lokuak'), findsNothing);
  });

  testWidgets('owner di /login diarahkan ke owner', (tester) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-owner',
      role: UserRole.owner,
    );

    container.read(appRouterProvider).go('/login');
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan'), findsWidgets);
    expect(find.text('Masuk ke Seblak Lokuak'), findsNothing);
  });

  testWidgets('guest bisa ke register lalu kembali ke login', (tester) async {
    await pumpApp(tester);

    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(find.text('Masuk ke Seblak Lokuak'), findsNothing);
    // Konten muat di 390x844, switch menempel di bawah dengan padding xl.
    expect(tester.getBottomLeft(find.text('Masuk')).dy, greaterThan(844 - 48));

    await tester.ensureVisible(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Seblak Lokuak'), findsOneWidget);
    expect(find.text('Buat Akun Baru'), findsNothing);
  });

  testWidgets('register di layar sempit teks besar switch bisa dijangkau', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(320, 640), textScale: 2);

    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun Baru'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Konfirmasi Kata Sandi'), findsOneWidget);

    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(tester.getBottomLeft(find.text('Masuk')).dy, lessThanOrEqualTo(640));
    expect(tester.takeException(), isNull);
  });
}
