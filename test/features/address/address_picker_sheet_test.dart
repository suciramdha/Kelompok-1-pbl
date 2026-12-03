import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/address/presentation/widgets/address_picker_sheet.dart';

Future<void> pumpPickerSheet(
  WidgetTester tester, {
  String? addressLabel = 'Bandung',
  String? address = 'Jl. Asia Afrika No. 1, Bandung',
  bool isLoading = false,
  bool hasError = false,
  VoidCallback? onSearch,
  VoidCallback? onConfirm,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AddressPickerSheet(
              addressLabel: addressLabel,
              address: address,
              isLoading: isLoading,
              hasError: hasError,
              onSearch: onSearch ?? () {},
              onConfirm: onConfirm ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('loading menampilkan Mencari alamat sebagai live region', (
    tester,
  ) async {
    await pumpPickerSheet(
      tester,
      addressLabel: null,
      address: null,
      isLoading: true,
    );

    expect(find.text('Mencari alamat...'), findsOneWidget);

    final liveRegions = tester
        .widgetList<Semantics>(
          find.ancestor(
            of: find.text('Mencari alamat...'),
            matching: find.byType(Semantics),
          ),
        )
        .where((widget) => widget.properties.liveRegion == true);
    expect(liveRegions, isNotEmpty);
  });

  testWidgets('alamat terdeteksi menampilkan label dan baris alamat', (
    tester,
  ) async {
    await pumpPickerSheet(tester);

    expect(find.text('Pilih lokasi'), findsOneWidget);
    expect(find.text('Bandung'), findsOneWidget);
    expect(find.text('Jl. Asia Afrika No. 1, Bandung'), findsOneWidget);
  });

  testWidgets('error menampilkan pesan alamat tidak terdeteksi', (
    tester,
  ) async {
    await pumpPickerSheet(
      tester,
      addressLabel: null,
      address: null,
      hasError: true,
    );

    expect(
      find.text('Alamat tidak terdeteksi. Geser peta atau cari alamat lain.'),
      findsOneWidget,
    );
  });

  testWidgets('tombol Konfirmasi memanggil callback', (tester) async {
    var confirmed = 0;
    await pumpPickerSheet(tester, onConfirm: () => confirmed++);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();

    expect(confirmed, 1);
  });

  testWidgets('320 dp + text scale 2.0 tidak overflow', (tester) async {
    await pumpPickerSheet(
      tester,
      address:
          'Jl. Asia Afrika No. 1, Kelurahan Cikawao, Kecamatan Lengkong, '
          'Kota Bandung, Jawa Barat',
      size: const Size(320, 844),
      textScale: 2,
    );

    expect(find.text('Pilih lokasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
