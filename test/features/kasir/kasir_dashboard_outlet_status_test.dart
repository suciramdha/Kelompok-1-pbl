import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';
import 'package:lokuak/features/kasir/presentation/models/kasir_dashboard_data.dart';
import 'package:lokuak/features/kasir/presentation/pages/kasir_order_board_page.dart';
import 'package:lokuak/features/kasir/presentation/providers/kasir_providers.dart';
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';
import 'package:lokuak/features/outlet/presentation/providers/outlet_providers.dart';

import '../../helpers/test_fonts.dart';

Future<void> _pumpDashboard(
  WidgetTester tester, {
  required OutletStatus status,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        kasirDashboardProvider.overrideWith(
          (ref) => Stream.value(KasirDashboardData.fromOrders(const [])),
        ),
        outletStatusProvider.overrideWith((ref) => Stream.value(status)),
        sessionProvider.overrideWithValue(
          const AuthSession(
            id: 'uuid-kasir',
            email: 'kasir@lokuak.dev',
            role: UserRole.kasir,
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const KasirOrderBoardPage(),
        builder: (context, child) => MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('dashboard kasir menyebut outlet buka secara eksplisit', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      status: const OutletHours().statusAt(DateTime.utc(2026, 12, 29, 5)),
    );

    expect(find.text('Outlet buka'), findsOneWidget);
    expect(find.text('Buka sampai 22.00 · Sinkron real-time'), findsOneWidget);
    expect(find.text('Kasir POS Aktif'), findsNothing);
  });

  testWidgets('dashboard kasir menyebut outlet tutup dan pesanan lama', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      status: const OutletHours().statusAt(DateTime.utc(2026, 12, 28, 18, 32)),
      size: const Size(320, 844),
      textScale: 1.6,
    );

    expect(find.text('Outlet tutup'), findsOneWidget);
    expect(
      find.text('Buka lagi 10.00 · Pesanan lama tetap bisa diproses'),
      findsOneWidget,
    );
    expect(find.text('Kasir POS Aktif'), findsNothing);
  });

  testWidgets('dashboard kasir membedakan tutup sementara', (tester) async {
    await _pumpDashboard(
      tester,
      status: const OutletHours(temporarilyClosed: true)
          .statusAt(DateTime.utc(2026, 12, 29, 5)),
    );

    expect(find.text('Outlet tutup sementara'), findsOneWidget);
    expect(
      find.text('Pesanan baru ditolak · Pesanan lama tetap bisa diproses'),
      findsOneWidget,
    );
  });

  testWidgets('dashboard kasir menyebut buka 24 jam', (tester) async {
    await _pumpDashboard(
      tester,
      status: const OutletHours(
        openingTime: OutletClockTime(10, 0),
        closingTime: OutletClockTime(10, 0),
      ).statusAt(DateTime.utc(2026, 12, 28, 18, 32)),
    );

    expect(find.text('Outlet buka 24 jam'), findsOneWidget);
    expect(find.text('Buka 24 jam · Sinkron real-time'), findsOneWidget);
  });
}
