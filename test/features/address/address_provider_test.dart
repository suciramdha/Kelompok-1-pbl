import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/address/domain/entities/saved_address.dart';
import 'package:lokuak/features/address/presentation/providers/address_provider.dart';
import 'package:lokuak/features/auth/domain/entities/auth_session.dart';
import 'package:lokuak/features/auth/domain/entities/user_role.dart';
import 'package:lokuak/features/auth/presentation/providers/auth_providers.dart';

import '../../fixtures/address/address_fixture.dart';
import '../../helpers/fake_address_repository.dart';

SavedAddress _address(
  String id, {
  String label = 'Alamat',
  bool isPrimary = false,
}) {
  return SavedAddress(
    id: id,
    label: label,
    recipientName: 'Siti Rahmawati',
    phone: '0812-3456-7890',
    addressLine: 'Jl. Contoh No. 1, Kota Bandung',
    latitude: -6.9025,
    longitude: 107.5935,
    isPrimary: isPrimary,
  );
}

int _primaryCount(ProviderContainer container) => container
    .read(addressProvider)
    .value!
    .where((address) => address.isPrimary)
    .length;

Future<ProviderContainer> _container({List<SavedAddress>? seed}) async {
  final container = ProviderContainer.test(
    overrides: [
      addressRepositoryProvider.overrideWithValue(
        FakeAddressRepository(seed: seed ?? addressFixture),
      ),
      sessionProvider.overrideWithValue(
        const AuthSession(id: 'test-user', role: UserRole.user),
      ),
    ],
  );
  await container.read(addressProvider.future);
  return container;
}

void main() {
  test('data awal punya tepat satu alamat utama', () async {
    final container = await _container();

    final state = container.read(addressProvider).value!;

    expect(state, hasLength(2));
    expect(_primaryCount(container), 1);
    expect(container.read(primaryAddressProvider)?.id, 'addr-home');
  });

  test('alamat pertama pada daftar kosong otomatis menjadi utama', () async {
    final container = await _container(seed: const []);
    expect(container.read(addressProvider).value!.isEmpty, isTrue);

    await container.read(addressProvider.notifier).add(_address('addr-new'));

    final state = container.read(addressProvider).value!;
    expect(state, hasLength(1));
    expect(container.read(primaryAddressProvider)?.id, 'addr-new');
    expect(_primaryCount(container), 1);
  });

  test('menambah alamat utama mencabut status utama sebelumnya', () async {
    final container = await _container();

    await container
        .read(addressProvider.notifier)
        .add(_address('addr-new', isPrimary: true));

    final state = container.read(addressProvider).value!;
    expect(state, hasLength(3));
    expect(container.read(primaryAddressProvider)?.id, 'addr-new');
    expect(_primaryCount(container), 1);
    expect(
      state.firstWhere((address) => address.id == 'addr-home').isPrimary,
      isFalse,
    );
  });

  test('update selalu menyisakan tepat satu alamat utama', () async {
    final container = await _container();
    final notifier = container.read(addressProvider.notifier);

    // Mengubah alamat utama menjadi bukan utama: alamat lain dipromosikan.
    await notifier.edit(_address('addr-home', label: 'Rumah Baru'));
    var state = container.read(addressProvider).value!;
    expect(_primaryCount(container), 1);
    expect(container.read(primaryAddressProvider)?.id, 'addr-office');

    // Mengubah alamat biasa menjadi utama: yang lama dicabut.
    await notifier.edit(_address('addr-home', isPrimary: true));
    state = container.read(addressProvider).value!;
    expect(_primaryCount(container), 1);
    expect(container.read(primaryAddressProvider)?.id, 'addr-home');
    expect(state, hasLength(2));
  });

  test('update alamat tidak dikenal tidak mengubah state', () async {
    final container = await _container();
    final before = container.read(addressProvider).value!;

    await expectLater(
      container.read(addressProvider.notifier).edit(_address('addr-unknown')),
      throwsA(isA<StateError>()),
    );

    final after = container.read(addressProvider).value!;
    expect(
      after.map((address) => address.id),
      before.map((address) => address.id),
    );
    expect(container.read(primaryAddressProvider)?.id, 'addr-home');
  });

  test('menghapus alamat utama mempromosikan alamat berikutnya', () async {
    final container = await _container();

    await container.read(addressProvider.notifier).remove('addr-home');

    final state = container.read(addressProvider).value!;
    expect(state, hasLength(1));
    expect(container.read(primaryAddressProvider)?.id, 'addr-office');
    expect(_primaryCount(container), 1);
  });

  test(
    'setPrimary mencabut status utama lain dan mengabaikan id asing',
    () async {
      final container = await _container();
      final notifier = container.read(addressProvider.notifier);

      await notifier.setPrimary('addr-office');
      expect(container.read(primaryAddressProvider)?.id, 'addr-office');
      expect(_primaryCount(container), 1);

      await expectLater(
        notifier.setPrimary('addr-unknown'),
        throwsA(isA<StateError>()),
      );
      expect(container.read(primaryAddressProvider)?.id, 'addr-office');
      expect(_primaryCount(container), 1);
    },
  );

  test('primaryAddressProvider mengikuti perubahan state', () async {
    final container = await _container();

    expect(container.read(primaryAddressProvider)?.id, 'addr-home');

    await container.read(addressProvider.notifier).setPrimary('addr-office');
    expect(container.read(primaryAddressProvider)?.id, 'addr-office');

    await container.read(addressProvider.notifier).remove('addr-office');
    expect(container.read(primaryAddressProvider)?.id, 'addr-home');
  });
}
