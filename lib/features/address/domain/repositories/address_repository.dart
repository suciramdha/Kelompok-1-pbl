import '../entities/saved_address.dart';

/// Akses tabel `addresses` milik user aktif.
///
/// Invariant satu alamat utama dijaga trigger database; klien tidak
/// membersihkan alamat utama lain sendiri.
abstract interface class AddressRepository {
  Future<List<SavedAddress>> fetchAddresses();

  Future<SavedAddress> createAddress(SavedAddress address);

  Future<SavedAddress> updateAddress(SavedAddress address);

  Future<void> deleteAddress(String id);

  Future<void> setPrimary(String id);
}
