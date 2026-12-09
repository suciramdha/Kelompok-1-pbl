// MOCK ONLY — data awal untuk test alamat; bukan sumber data aplikasi.
import 'package:lokuak/features/address/domain/entities/saved_address.dart';

const addressFixture = <SavedAddress>[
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
