import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/location/geocoding_service.dart';

void main() {
  test('geocoding tidak didukung mengembalikan hasil kosong', () async {
    const service = UnsupportedGeocodingService();

    expect(await service.reverseGeocode(-0.5, 100.7), isNull);
    expect(await service.search('Padang'), isEmpty);
  });
}
