/// Alamat tersimpan yang ditampilkan di fitur Kelola Alamat.
///
/// View model UI-only; tidak ada serialisasi atau kontrak backend.
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.addressLine,
    required this.latitude,
    required this.longitude,
    this.detail = '',
    this.note = '',
    this.isPrimary = false,
  });

  final String id;
  final String label;
  final String recipientName;
  final String phone;
  final String addressLine;
  final String detail;
  final String note;
  final double latitude;
  final double longitude;
  final bool isPrimary;

  SavedAddress copyWith({
    String? id,
    String? label,
    String? recipientName,
    String? phone,
    String? addressLine,
    String? detail,
    String? note,
    double? latitude,
    double? longitude,
    bool? isPrimary,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      recipientName: recipientName ?? this.recipientName,
      phone: phone ?? this.phone,
      addressLine: addressLine ?? this.addressLine,
      detail: detail ?? this.detail,
      note: note ?? this.note,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

/// Titik yang dipilih dari peta.
class AddressPicked {
  const AddressPicked({
    required this.latitude,
    required this.longitude,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String? address;
}

/// Argumen awal untuk membuka map picker pada posisi/alamat tertentu.
class AddressPickerArgs {
  const AddressPickerArgs({
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
}
