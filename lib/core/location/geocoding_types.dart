/// Alamat hasil reverse geocoding atau pencarian yang siap ditampilkan.
class GeocodedAddress {
  const GeocodedAddress({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.address,
  });

  final double latitude;
  final double longitude;
  final String label;
  final String address;
}

/// Kontrak geocoding agar UI tidak bergantung langsung pada plugin native.
abstract interface class GeocodingService {
  Future<GeocodedAddress?> reverseGeocode(double latitude, double longitude);

  Future<List<GeocodedAddress>> search(String query);
}
