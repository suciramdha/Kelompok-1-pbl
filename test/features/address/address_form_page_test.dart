import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/address/presentation/pages/address_form_page.dart';
import 'package:lokuak/features/address/presentation/providers/address_provider.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';

import '../../fixtures/address/address_fixture.dart';
import '../../helpers/fake_address_repository.dart';

Future<void> pumpAddressForm(
  WidgetTester tester, {
  String? addressId,
  Size size = const Size(390, 2000),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        addressRepositoryProvider.overrideWithValue(
          FakeAddressRepository(seed: addressFixture),
        ),
        sessionProvider.overrideWithValue(
          const AuthSession(id: 'test-user', role: UserRole.user),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: AddressFormPage(addressId: addressId),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('form baru menampilkan validasi field dan lokasi', (
    tester,
  ) async {
    await pumpAddressForm(tester);

    await tester.tap(find.text('Simpan Alamat'));
    await tester.pump();

    expect(find.text('Label alamat wajib diisi.'), findsOneWidget);
    expect(find.text('Nama penerima wajib diisi.'), findsOneWidget);
    expect(find.text('Nomor HP wajib diisi.'), findsOneWidget);
    expect(find.text('Alamat lengkap wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih lokasi di peta.'), findsWidgets);
  });

  testWidgets('form ubah alamat memuat nilai alamat tersimpan', (tester) async {
    await pumpAddressForm(tester, addressId: 'addr-home');

    expect(find.text('Ubah Alamat'), findsOneWidget);
    expect(find.text('Simpan Alamat'), findsOneWidget);
    expect(find.text('Hapus Alamat'), findsOneWidget);
    expect(find.text('Rumah'), findsWidgets);
    expect(find.text('Siti Rahmawati'), findsWidgets);
    expect(find.textContaining('Sukajadi'), findsWidgets);
  });

  testWidgets('id alamat tidak dikenal menampilkan not found', (tester) async {
    await pumpAddressForm(tester, addressId: 'missing');

    expect(find.text('Alamat tidak ditemukan'), findsOneWidget);
  });

  testWidgets('form baru 390 x 844 tidak overflow', (tester) async {
    await pumpAddressForm(tester, size: const Size(390, 844));

    expect(find.text('Tambah Alamat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('form baru 320 dp + text scale 2.0 tidak overflow', (
    tester,
  ) async {
    await pumpAddressForm(tester, size: const Size(320, 568), textScale: 2);

    expect(find.text('Tambah Alamat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('form ubah landscape phone tidak overflow', (tester) async {
    await pumpAddressForm(
      tester,
      addressId: 'addr-home',
      size: const Size(844, 390),
    );

    expect(find.text('Ubah Alamat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
