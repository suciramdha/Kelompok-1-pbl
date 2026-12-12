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

import '../helpers/auth_fakes.dart';
import '../helpers/test_fonts.dart';

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  required String userId,
  required UserRole role,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        supabaseConfiguredProvider.overrideWithValue(true),
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            current: AuthIdentity(id: userId, email: '$userId@lokuak.dev'),
          ),
        ),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(profiles: {userId: testProfile(userId, role)}),
        ),
        kasirDashboardProvider.overrideWith(
          (ref) => Stream.value(KasirDashboardData.fromOrders(const [])),
        ),
      ],
      child: const LokuakApp(),
    ),
  );
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(LokuakApp)));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('owner diarahkan ke placeholder staf dan tidak bisa ke shell', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      userId: 'uuid-owner',
      role: UserRole.owner,
    );

    expect(find.text('Dasbor Owner'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);

    container.read(appRouterProvider).go('/home');
    await tester.pumpAndSettle();

    expect(find.text('Dasbor Owner'), findsOneWidget);
    expect(find.text('Beranda'), findsNothing);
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
}
