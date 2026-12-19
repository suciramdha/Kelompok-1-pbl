import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';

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

/// Geocoding native tidak tersedia di web development.
///
/// Peta dan pemilihan titik manual tetap berjalan; pencarian alamat dan
/// reverse geocoding mengembalikan hasil kosong sampai ada keputusan layanan
/// geocoding web tersendiri.
class UnsupportedGeocodingService implements GeocodingService {
  const UnsupportedGeocodingService();

  @override
  Future<GeocodedAddress?> reverseGeocode(
    double latitude,
    double longitude,
  ) async => null;

  @override
  Future<List<GeocodedAddress>> search(String query) async => const [];
}

class NativeGeocodingService implements GeocodingService {
  const NativeGeocodingService();

  static const _locale = Locale('id', 'ID');

  @override
  Future<GeocodedAddress?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await Geocoding(locale: _locale)
          .placemarkFromCoordinates(latitude, longitude, locale: _locale);
      if (placemarks.isEmpty) return null;

      final placemark = placemarks.first;
      final address = _formatAddress(placemark);
      final coordinates = _formatCoordinates(latitude, longitude);

      return GeocodedAddress(
        latitude: latitude,
        longitude: longitude,
        label: _labelFor(placemark) ?? address ?? coordinates,
        address: address ?? coordinates,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<GeocodedAddress>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final locations = await Geocoding(locale: _locale)
          .locationFromAddress(trimmed, locale: _locale);

      final results = <GeocodedAddress>[];
      final seen = <String>{};

      for (final location in locations.take(5)) {
        final key =
            '${location.latitude.toStringAsFixed(4)},'
            '${location.longitude.toStringAsFixed(4)}';
        if (!seen.add(key)) continue;

        final reverse = await reverseGeocode(
          location.latitude,
          location.longitude,
        );
        results.add(
          reverse ??
              GeocodedAddress(
                latitude: location.latitude,
                longitude: location.longitude,
                label: trimmed,
                address: _formatCoordinates(
                  location.latitude,
                  location.longitude,
                ),
              ),
        );
      }

      return results;
    } catch (_) {
      return const [];
    }
  }

  /// Urutan komponen mengikuti gaya alamat Indonesia: jalan, kelurahan,
  /// kota/kecamatan, kabupaten/kota, provinsi, kode pos, negara.
  String? _formatAddress(Placemark placemark) {
    final street = _firstNonEmpty([placemark.thoroughfare, placemark.street]);
    final parts = _joinUnique([
      street,
      placemark.subLocality,
      placemark.locality,
      placemark.subAdministrativeArea,
      placemark.administrativeArea,
      placemark.postalCode,
      placemark.country,
    ]);
    return parts.isEmpty ? null : parts;
  }

  String? _labelFor(Placemark placemark) {
    return _firstNonEmpty([
      placemark.name,
      placemark.subLocality,
      placemark.locality,
      placemark.thoroughfare,
      placemark.street,
      placemark.administrativeArea,
    ]);
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  String _joinUnique(List<String?> values) {
    final seen = <String>{};
    final parts = <String>[];
    for (final value in values) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isEmpty) continue;
      if (!seen.add(trimmed.toLowerCase())) continue;
      parts.add(trimmed);
    }
    return parts.join(', ');
  }

  String _formatCoordinates(double latitude, double longitude) {
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }
}

final geocodingServiceProvider = Provider<GeocodingService>(
  (ref) => kIsWeb
      ? const UnsupportedGeocodingService()
      : const NativeGeocodingService(),
);
