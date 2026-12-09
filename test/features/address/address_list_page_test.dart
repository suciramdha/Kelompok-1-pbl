import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/app/theme/app_theme.dart';
import 'package:lokuak/features/address/presentation/pages/address_list_page.dart';
import 'package:lokuak/features/address/presentation/providers/address_provider.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';

import '../../fixtures/address/address_fixture.dart';
import '../../helpers/fake_address_repository.dart';

ProviderContainer _container({bool seeded = true}) {
  return ProviderContainer.test(
    overrides: [
      addressRepositoryProvider.overrideWithValue(
        FakeAddressRepository(seed: seeded ? addressFixture : const []),
      ),
      sessionProvider.overrideWithValue(
        const AuthSession(id: 'test-user', role: UserRole.user),
      ),
    ],
  );
}

Future<void> pumpAddressList(
  WidgetTester tester, {
  ProviderContainer? container,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container ?? _container(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const AddressListPage(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('data awal menampilkan daftar alamat tersimpan', (tester) async {
    await pumpAddressList(tester);

    expect(find.text('Alamat Tersimpan'), findsOneWidget);
    expect(find.text('Rumah'), findsOneWidget);
    expect(find.text('Kantor'), findsOneWidget);
    expect(find.text('Utama'), findsOneWidget);
  });

  testWidgets('daftar kosong menampilkan empty state tambah alamat', (
    tester,
  ) async {
    final container = _container(seeded: false);
    await container.read(addressProvider.future);
    expect(container.read(addressProvider).value!.isEmpty, isTrue);

    await pumpAddressList(tester, container: container);

    expect(find.text('Belum ada alamat'), findsOneWidget);
    expect(find.text('Tambah Alamat'), findsOneWidget);
  });

  testWidgets('320 dp + text scale 2.0 tidak overflow', (tester) async {
    await pumpAddressList(tester, size: const Size(320, 568), textScale: 2);

    expect(find.text('Alamat Tersimpan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape phone tidak overflow', (tester) async {
    await pumpAddressList(tester, size: const Size(844, 390));

    expect(find.text('Alamat Tersimpan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
