// MOCK ONLY — hapus saat backend tersedia.
import '../models/saved_address.dart';

/// Data alamat awal untuk prototype Kelola Alamat.
abstract final class AddressMock {
  static const defaultLatitude = -6.9025;
  static const defaultLongitude = 107.5935;
  static const defaultZoom = 16.0;

  static const addresses = <SavedAddress>[
    SavedAddress(
      id: 'addr-home',
      label: 'Rumah',
      recipientName: 'Siti Rahmawati',
      phone: '0812-3456-7890',
      addressLine: 'Jl. Sukajadi Indah RT 02/06, Sukajadi, Kota Bandung',
      detail: 'Pagar hitam, seberang warung kopi',
      note: '',
      latitude: -6.9025,
      longitude: 107.5935,
      isPrimary: true,
    ),
    SavedAddress(
      id: 'addr-office',
      label: 'Kantor',
      recipientName: 'Siti Rahmawati',
      phone: '0812-3456-7890',
      addressLine: 'Jl. Jenderal Sudirman No. 52, Jakarta Selatan',
      detail: 'Lantai 3, resepsionis',
      note: 'Titip ke resepsionis',
      latitude: -6.2245,
      longitude: 106.8090,
      isPrimary: false,
    ),
  ];
}
