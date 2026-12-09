// MOCK ONLY — repository palsu untuk test; bukan sumber data aplikasi.
import 'package:lokuak/features/address/domain/entities/saved_address.dart';
import 'package:lokuak/features/address/domain/repositories/address_repository.dart';

/// Menjaga invariant satu alamat utama seperti trigger database.
class FakeAddressRepository implements AddressRepository {
  FakeAddressRepository({List<SavedAddress> seed = const []})
    : _addresses = [...seed];

  final List<SavedAddress> _addresses;
  int _sequence = 0;

  @override
  Future<List<SavedAddress>> fetchAddresses() async => [..._addresses];

  @override
  Future<SavedAddress> createAddress(SavedAddress address) async {
    final created = address.copyWith(
      id: address.id.isEmpty ? 'addr-${_sequence++}' : address.id,
      isPrimary: address.isPrimary || _addresses.isEmpty,
    );
    if (created.isPrimary) _demoteOthers(created.id);
    _addresses.add(created);
    return created;
  }

  @override
  Future<SavedAddress> updateAddress(SavedAddress address) async {
    final index = _addresses.indexWhere((item) => item.id == address.id);
    if (index < 0) throw StateError('address_not_found');
    var next = address;
    final wasPrimary = _addresses[index].isPrimary;
    if (wasPrimary && !address.isPrimary) {
      final replacement = _addresses.where((item) => item.id != address.id);
      if (replacement.isEmpty) {
        next = address.copyWith(isPrimary: true);
      } else {
        final promoted = replacement.first.copyWith(isPrimary: true);
        _addresses[_addresses.indexWhere((i) => i.id == promoted.id)] =
            promoted;
      }
    }
    if (next.isPrimary) _demoteOthers(next.id);
    _addresses[index] = next;
    return next;
  }

  @override
  Future<void> deleteAddress(String id) async {
    final wasPrimary = _addresses.any(
      (item) => item.id == id && item.isPrimary,
    );
    _addresses.removeWhere((item) => item.id == id);
    if (wasPrimary && _addresses.isNotEmpty) {
      _addresses[0] = _addresses[0].copyWith(isPrimary: true);
    }
  }

  @override
  Future<void> setPrimary(String id) async {
    final index = _addresses.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('address_not_found');
    _demoteOthers(id);
    _addresses[index] = _addresses[index].copyWith(isPrimary: true);
  }

  void _demoteOthers(String id) {
    for (var index = 0; index < _addresses.length; index++) {
      if (_addresses[index].id == id) continue;
      _addresses[index] = _addresses[index].copyWith(isPrimary: false);
    }
  }
}
