// MOCK ONLY — state alamat sementara.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/address_mock.dart';
import '../models/saved_address.dart';

class AddressState {
  const AddressState({required this.addresses});

  final List<SavedAddress> addresses;

  bool get isEmpty => addresses.isEmpty;

  /// Alamat utama; jatuh ke alamat pertama bila tidak ada yang ditandai.
  SavedAddress? get primary {
    for (final address in addresses) {
      if (address.isPrimary) return address;
    }
    return addresses.isEmpty ? null : addresses.first;
  }
}

class AddressNotifier extends Notifier<AddressState> {
  @override
  AddressState build() =>
      AddressState(addresses: List.unmodifiable(AddressMock.addresses));

  void add(SavedAddress address) {
    // Alamat pertama selalu menjadi utama.
    final incoming = state.addresses.isEmpty
        ? address.copyWith(isPrimary: true)
        : address;

    final next = incoming.isPrimary
        ? state.addresses
              .map(
                (item) =>
                    item.isPrimary ? item.copyWith(isPrimary: false) : item,
              )
              .toList()
        : [...state.addresses];
    next.add(incoming);

    _commit(next);
  }

  void update(SavedAddress address) {
    final index = state.addresses.indexWhere((item) => item.id == address.id);
    if (index < 0) return;

    final wasPrimary = state.addresses[index].isPrimary;
    final next = [...state.addresses];
    next[index] = address;

    if (address.isPrimary) {
      for (var i = 0; i < next.length; i++) {
        if (i != index) next[i] = next[i].copyWith(isPrimary: false);
      }
    } else if (wasPrimary && !next.any((item) => item.isPrimary)) {
      // Jangan pernah menyisakan nol alamat utama; promosikan alamat lain,
      // atau pertahankan alamat ini bila memang satu-satunya.
      final replacement = next.indexWhere((item) => item.id != address.id);
      final promoteIndex = replacement < 0 ? index : replacement;
      next[promoteIndex] = next[promoteIndex].copyWith(isPrimary: true);
    }

    _commit(next);
  }

  void remove(String id) {
    final next = state.addresses.where((item) => item.id != id).toList();
    if (next.isEmpty) {
      _commit(next);
      return;
    }
    if (!next.any((item) => item.isPrimary)) {
      next[0] = next[0].copyWith(isPrimary: true);
    }
    _commit(next);
  }

  void setPrimary(String id) {
    if (!state.addresses.any((item) => item.id == id)) return;
    _commit(
      state.addresses
          .map((item) => item.copyWith(isPrimary: item.id == id))
          .toList(),
    );
  }

  SavedAddress? addressById(String id) {
    for (final address in state.addresses) {
      if (address.id == id) return address;
    }
    return null;
  }

  void _commit(List<SavedAddress> addresses) {
    state = AddressState(addresses: List.unmodifiable(addresses));
  }
}

final addressProvider = NotifierProvider<AddressNotifier, AddressState>(
  AddressNotifier.new,
);

final primaryAddressProvider = Provider<SavedAddress?>(
  (ref) => ref.watch(addressProvider).primary,
);
