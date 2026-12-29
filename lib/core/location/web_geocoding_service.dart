import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'geocoding_types.dart';

/// Geocoding web memakai Nominatim OpenStreetMap.
///
/// Hanya dipakai di web; Android tetap memakai geocoding native. Request
/// dibatasi seperlunya: hasil pencarian maksimal lima, reverse dan search
/// di-cache di memori, dan pemanggil UI sudah memberi debounce saat peta
/// digeser. Yang dikirim hanya koordinat titik yang dipilih atau query
/// alamat yang memang diketik pengguna.
class WebGeocodingService implements GeocodingService {
  WebGeocodingService({
    http.Client? client,
    Uri? baseUri,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _baseUri = baseUri ?? Uri.https('nominatim.openstreetmap.org');

  final http.Client _client;
  final Uri _baseUri;
  final Duration timeout;

  static const _maxCacheEntries = 50;
  static const _headers = {
    'Accept': 'application/json',
    'Accept-Language': 'id',
    // Browser dapat mengabaikan User-Agent kustom; header ini tetap
    // mengidentifikasi aplikasi pada platform yang mengizinkannya.
    'User-Agent': 'id.lokuak.app/0.1.0 (Seblak Lokuak)',
  };

  final _reverseCache = <String, GeocodedAddress>{};
  final _searchCache = <String, List<GeocodedAddress>>{};

  @override
  Future<GeocodedAddress?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    final key =
        '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';
    final cached = _reverseCache[key];
    if (cached != null) return cached;

    final uri = _baseUri.replace(
      path: '/reverse',
      queryParameters: {
        'format': 'jsonv2',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'id',
      },
    );

    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(timeout);
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['error'] != null) return null;

      final result = _parsePlace(
        decoded,
        fallbackLatitude: latitude,
        fallbackLongitude: longitude,
      );
      if (result != null) _putCache(_reverseCache, key, result);
      return result;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<GeocodedAddress>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final key = trimmed.toLowerCase();
    final cached = _searchCache[key];
    if (cached != null) return cached;

    final uri = _baseUri.replace(
      path: '/search',
      queryParameters: {
        'format': 'jsonv2',
        'q': trimmed,
        'limit': '5',
        'countrycodes': 'id',
        'addressdetails': '1',
        'accept-language': 'id',
      },
    );

    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(timeout);
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      if (decoded is! List) return const [];

      final results = <GeocodedAddress>[];
      final seen = <String>{};
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final result = _parsePlace(item);
        if (result == null) continue;
        final dedupeKey =
            '${result.latitude.toStringAsFixed(4)},'
            '${result.longitude.toStringAsFixed(4)}';
        if (!seen.add(dedupeKey)) continue;
        results.add(result);
        if (results.length == 5) break;
      }

      final immutable = List<GeocodedAddress>.unmodifiable(results);
      _putCache(_searchCache, key, immutable);
      return immutable;
    } catch (_) {
      return const [];
    }
  }

  GeocodedAddress? _parsePlace(
    Map<String, dynamic> place, {
    double? fallbackLatitude,
    double? fallbackLongitude,
  }) {
    final latitude =
        double.tryParse(place['lat']?.toString() ?? '') ?? fallbackLatitude;
    final longitude =
        double.tryParse(place['lon']?.toString() ?? '') ?? fallbackLongitude;
    if (latitude == null || longitude == null) return null;

    final rawAddress = place['address'];
    final addressMap = rawAddress is Map<String, dynamic>
        ? rawAddress
        : const <String, dynamic>{};

    String? field(List<String> names) {
      for (final name in names) {
        final value = addressMap[name]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
      return null;
    }

    final road = field(['road', 'pedestrian', 'footway', 'path']);
    final houseNumber = field(['house_number']);
    final street = road == null
        ? null
        : houseNumber == null
        ? road
        : '$road No. $houseNumber';
    final suburb = field(['suburb', 'neighbourhood', 'village', 'hamlet']);
    final city = field(['city', 'town', 'municipality', 'county']);
    final state = field(['state']);
    final postcode = field(['postcode']);
    final country = field(['country']);

    final displayName = place['display_name']?.toString().trim() ?? '';
    final formatted = _joinUnique([
      street,
      suburb,
      city,
      state,
      postcode,
      country,
    ]);
    final address = formatted.isNotEmpty
        ? formatted
        : displayName.isNotEmpty
        ? displayName
        : _formatCoordinates(latitude, longitude);

    final name = place['name']?.toString().trim() ?? '';
    final label =
        _firstNonEmpty([
          name,
          street,
          suburb,
          city,
          displayName.split(',').first,
        ]) ??
        address;

    return GeocodedAddress(
      latitude: latitude,
      longitude: longitude,
      label: label,
      address: address,
    );
  }

  void _putCache<T>(Map<String, T> cache, String key, T value) {
    cache.remove(key);
    cache[key] = value;
    while (cache.length > _maxCacheEntries) {
      cache.remove(cache.keys.first);
    }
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
