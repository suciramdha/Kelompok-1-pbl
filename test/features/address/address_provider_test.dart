import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/features/address/presentation/models/saved_address.dart';
import 'package:lokuak/features/address/presentation/providers/address_provider.dart';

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

int _primaryCount(AddressState state) =>
    state.addresses.where((address) => address.isPrimary).length;

List<SavedAddress> _withoutSeed(ProviderContainer container) {
  final notifier = container.read(addressProvider.notifier);
  for (final address in container.read(addressProvider).addresses.toList()) {
    notifier.remove(address.id);
  }
  return container.read(addressProvider).addresses;
}

void main() {
  test('data awal punya tepat satu alamat utama', () {
    final container = ProviderContainer.test();

    final state = container.read(addressProvider);

    expect(state.addresses, hasLength(2));
    expect(_primaryCount(state), 1);
    expect(state.primary?.id, 'addr-home');
    expect(container.read(primaryAddressProvider)?.id, 'addr-home');
  });

  test('alamat pertama pada daftar kosong otomatis menjadi utama', () {
    final container = ProviderContainer.test();
    _withoutSeed(container);
    expect(container.read(addressProvider).isEmpty, isTrue);

    container.read(addressProvider.notifier).add(_address('addr-new'));

    final state = container.read(addressProvider);
    expect(state.addresses, hasLength(1));
    expect(state.primary?.id, 'addr-new');
    expect(_primaryCount(state), 1);
  });

  test('menambah alamat utama mencabut status utama sebelumnya', () {
    final container = ProviderContainer.test();

    container
        .read(addressProvider.notifier)
        .add(_address('addr-new', isPrimary: true));

    final state = container.read(addressProvider);
    expect(state.addresses, hasLength(3));
    expect(state.primary?.id, 'addr-new');
    expect(_primaryCount(state), 1);
    expect(
      state.addresses
          .firstWhere((address) => address.id == 'addr-home')
          .isPrimary,
      isFalse,
    );
  });

  test('update selalu menyisakan tepat satu alamat utama', () {
    final container = ProviderContainer.test();
    final notifier = container.read(addressProvider.notifier);

    // Mengubah alamat utama menjadi bukan utama: alamat lain dipromosikan.
    notifier.update(_address('addr-home', label: 'Rumah Baru'));
    var state = container.read(addressProvider);
    expect(_primaryCount(state), 1);
    expect(state.primary?.id, 'addr-office');

    // Mengubah alamat biasa menjadi utama: yang lama dicabut.
    notifier.update(_address('addr-home', isPrimary: true));
    state = container.read(addressProvider);
    expect(_primaryCount(state), 1);
    expect(state.primary?.id, 'addr-home');
  });

  test('update alamat tidak dikenal diabaikan', () {
    final container = ProviderContainer.test();
    final before = container.read(addressProvider);

    container.read(addressProvider.notifier).update(_address('addr-unknown'));

    final after = container.read(addressProvider);
    expect(
      after.addresses.map((address) => address.id),
      before.addresses.map((a) => a.id),
    );
    expect(after.primary?.id, 'addr-home');
  });

  test('menghapus alamat utama mempromosikan alamat berikutnya', () {
    final container = ProviderContainer.test();

    container.read(addressProvider.notifier).remove('addr-home');

    final state = container.read(addressProvider);
    expect(state.addresses, hasLength(1));
    expect(state.primary?.id, 'addr-office');
    expect(_primaryCount(state), 1);
  });

  test('setPrimary mencabut status utama lain dan mengabaikan id asing', () {
    final container = ProviderContainer.test();
    final notifier = container.read(addressProvider.notifier);

    notifier.setPrimary('addr-office');
    var state = container.read(addressProvider);
    expect(state.primary?.id, 'addr-office');
    expect(_primaryCount(state), 1);

    notifier.setPrimary('addr-unknown');
    state = container.read(addressProvider);
    expect(state.primary?.id, 'addr-office');
    expect(_primaryCount(state), 1);
  });

  test('primaryAddressProvider mengikuti perubahan state', () {
    final container = ProviderContainer.test();

    expect(container.read(primaryAddressProvider)?.id, 'addr-home');

    container.read(addressProvider.notifier).setPrimary('addr-office');
    expect(container.read(primaryAddressProvider)?.id, 'addr-office');

    container.read(addressProvider.notifier).remove('addr-office');
    expect(container.read(primaryAddressProvider)?.id, 'addr-home');
  });
}
