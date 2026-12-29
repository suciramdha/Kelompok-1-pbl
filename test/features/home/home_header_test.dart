import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/home/presentation/widgets/home_header.dart';
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';

void main() {
  testWidgets('header Beranda menampilkan status outlet server', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: HomeHeader(
            onNotifications: () {},
            onChangeAddress: () {},
            outletStatus: const OutletHours(temporarilyClosed: true)
                .statusAt(DateTime.utc(2026, 12, 29, 5)),
          ),
        ),
      ),
    );

    expect(find.text('Tutup sementara'), findsOneWidget);
    expect(find.textContaining('Pesanan yang sudah masuk'), findsOneWidget);
    expect(find.text('Buka'), findsNothing);
  });
}
