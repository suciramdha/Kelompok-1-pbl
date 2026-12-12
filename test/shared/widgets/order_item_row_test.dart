import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/shared/widgets/order_item_row.dart';

import '../../helpers/test_fonts.dart';

Future<void> _pumpRow(
  WidgetTester tester, {
  String? note,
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
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: size.width,
              child: OrderItemRow(
                name: 'Seblak Original',
                quantity: 1,
                imageUrl: 'https://example.com/seblak.jpg',
                optionLines: const [(label: 'Topping', value: 'Kerupuk')],
                note: note,
                lineTotal: 15000,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('catatan tampil berlabel Catatan tanpa tanda kutip', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpRow(tester, note: 'Jangan pakai daun bawang');

    expect(
      find.textContaining('Catatan: Jangan pakai daun bawang'),
      findsOneWidget,
    );
    expect(find.textContaining('"Jangan pakai daun bawang"'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r'Catatan: Jangan pakai daun bawang')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('tanpa catatan untuk null, kosong, dan hanya spasi', (
    tester,
  ) async {
    for (final note in <String?>[null, '', '   ']) {
      await _pumpRow(tester, note: note);
      expect(find.textContaining('Catatan:'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('catatan panjang membungkus aman di 320 dp skala teks 2.0', (
    tester,
  ) async {
    await _pumpRow(
      tester,
      note:
          'Jangan pakai daun bawang dan pisahkan sambal untuk anak kecil '
          'karena terlalu pedas',
      size: const Size(320, 844),
      textScale: 2,
    );

    expect(
      find.textContaining('Catatan: Jangan pakai daun bawang'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
