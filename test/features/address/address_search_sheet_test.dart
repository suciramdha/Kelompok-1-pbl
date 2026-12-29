import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/core/location/geocoding_service.dart';
import 'package:lokuak/features/address/presentation/widgets/address_search_sheet.dart';

class _FakeGeocodingService implements GeocodingService {
  int searchCount = 0;

  static const result = GeocodedAddress(
    latitude: -6.9218,
    longitude: 107.6071,
    label: 'Bandung',
    address: 'Jl. Asia Afrika No. 1, Bandung',
  );

  @override
  Future<GeocodedAddress?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    return null;
  }

  @override
  Future<List<GeocodedAddress>> search(String query) async {
    searchCount++;
    if (query.trim().toLowerCase() == 'bandung') {
      return const [result];
    }
    if (query.trim().toLowerCase() == 'pasar') {
      return List.generate(
        7,
        (index) => GeocodedAddress(
          latitude: -0.46 - index / 1000,
          longitude: 100.4 + index / 1000,
          label: 'Pasar ${index + 1}',
          address: 'Alamat pasar ${index + 1}',
        ),
      );
    }
    return const [];
  }
}

Future<void> pumpSearchSheet(
  WidgetTester tester,
  GeocodingService service,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [geocodingServiceProvider.overrideWithValue(service)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: AddressSearchSheet()),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('query kosong menampilkan validasi minimal 3 karakter', (
    tester,
  ) async {
    final service = _FakeGeocodingService();
    await pumpSearchSheet(tester, service);

    await tester.tap(find.text('Cari'));
    await tester.pump();

    expect(find.text('Ketik minimal 3 karakter.'), findsOneWidget);
    expect(service.searchCount, 0);
  });

  testWidgets('pencarian Bandung menampilkan hasil dari geocoding', (
    tester,
  ) async {
    final service = _FakeGeocodingService();
    await pumpSearchSheet(tester, service);

    await tester.enterText(find.byType(TextField), 'Bandung');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();

    expect(service.searchCount, 1);
    expect(find.text(_FakeGeocodingService.result.label), findsWidgets);
    expect(find.text(_FakeGeocodingService.result.address), findsOneWidget);
    expect(find.text('Ketik minimal 3 karakter.'), findsNothing);
  });

  testWidgets('sheet tidak menampilkan gate web dan hasil dibatasi 5', (
    tester,
  ) async {
    final service = _FakeGeocodingService();
    await pumpSearchSheet(tester, service);

    expect(
      find.textContaining('Pencarian alamat belum tersedia di web'),
      findsNothing,
    );

    await tester.enterText(find.byType(TextField), 'Pasar');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();

    expect(service.searchCount, 1);
    expect(find.text('Pasar 1'), findsOneWidget);
    expect(find.text('Pasar 5'), findsOneWidget);
    expect(find.text('Pasar 6'), findsNothing);
  });
}
