import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/supabase_address_repository.dart';
import '../../domain/entities/saved_address.dart';
import '../../domain/repositories/address_repository.dart';

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => SupabaseAddressRepository(),
);

class AddressController extends AsyncNotifier<List<SavedAddress>> {
  AddressRepository get _repository => ref.read(addressRepositoryProvider);

  @override
  Future<List<SavedAddress>> build() async {
    final session = ref.watch(sessionProvider);
    if (session == null) return const <SavedAddress>[];
    return ref.watch(addressRepositoryProvider).fetchAddresses();
  }

  Future<void> add(SavedAddress address) async {
    await _repository.createAddress(address);
    await _reload();
  }

  Future<void> edit(SavedAddress address) async {
    await _repository.updateAddress(address);
    await _reload();
  }

  Future<void> remove(String id) async {
    await _repository.deleteAddress(id);
    await _reload();
  }

  Future<void> setPrimary(String id) async {
    await _repository.setPrimary(id);
    await _reload();
  }

  SavedAddress? addressById(String id) {
    for (final address in state.value ?? const <SavedAddress>[]) {
      if (address.id == id) return address;
    }
    return null;
  }

  Future<void> _reload() async {
    final addresses = await _repository.fetchAddresses();
    if (!ref.mounted) return;
    state = AsyncData(addresses);
  }
}

final addressProvider =
    AsyncNotifierProvider<AddressController, List<SavedAddress>>(
      AddressController.new,
    );

/// Alamat utama untuk header dan kartu keranjang.
final primaryAddressProvider = Provider<SavedAddress?>((ref) {
  final addresses = ref.watch(addressProvider).value ?? const <SavedAddress>[];
  for (final address in addresses) {
    if (address.isPrimary) return address;
  }
  return addresses.isEmpty ? null : addresses.first;
});
