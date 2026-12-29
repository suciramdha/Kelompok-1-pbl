import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lokuak/core/location/web_geocoding_service.dart';

void main() {
  group('WebGeocodingService', () {
    test('reverse mem-parsing alamat Nominatim dan memakai cache', () async {
      var requests = 0;
      late Uri requestedUri;
      late Map<String, String> requestedHeaders;
      final service = WebGeocodingService(
        client: MockClient((request) async {
          requests++;
          requestedUri = request.url;
          requestedHeaders = request.headers;
          return http.Response(
            jsonEncode({
              'lat': '-0.9490000',
              'lon': '100.3540000',
              'name': '',
              'display_name':
                  'Jalan Rasuna Said, Silaing Atas, Padang Panjang, '
                  'Sumatera Barat, 27118, Indonesia',
              'address': {
                'road': 'Jalan Rasuna Said',
                'suburb': 'Silaing Atas',
                'city': 'Padang Panjang',
                'state': 'Sumatera Barat',
                'postcode': '27118',
                'country': 'Indonesia',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final first = await service.reverseGeocode(-0.949, 100.354);
      final second = await service.reverseGeocode(-0.949, 100.354);

      expect(requests, 1);
      expect(requestedUri.host, 'nominatim.openstreetmap.org');
      expect(requestedUri.path, '/reverse');
      expect(requestedUri.queryParameters['accept-language'], 'id');
      expect(requestedHeaders['Accept-Language'], 'id');
      expect(requestedHeaders['User-Agent'], contains('id.lokuak.app'));
      expect(first?.label, 'Jalan Rasuna Said');
      expect(
        first?.address,
        'Jalan Rasuna Said, Silaing Atas, Padang Panjang, '
        'Sumatera Barat, 27118, Indonesia',
      );
      expect(second, same(first));
    });

    test('search membatasi hasil Indonesia dan memakai cache', () async {
      var requests = 0;
      late Uri requestedUri;
      final service = WebGeocodingService(
        client: MockClient((request) async {
          requests++;
          requestedUri = request.url;
          return http.Response(
            jsonEncode([
              {
                'lat': '-0.949',
                'lon': '100.354',
                'name': 'Pasar Padang Panjang',
                'display_name': 'Pasar Padang Panjang, Sumatera Barat',
                'address': {
                  'city': 'Padang Panjang',
                  'state': 'Sumatera Barat',
                  'country': 'Indonesia',
                },
              },
              {
                'lat': '-0.94901',
                'lon': '100.35401',
                'name': 'Duplikat Dekat',
                'display_name': 'Duplikat Dekat',
                'address': {},
              },
            ]),
            200,
          );
        }),
      );

      final first = await service.search('  Pasar Padang Panjang ');
      final second = await service.search('pasar padang panjang');

      expect(requests, 1);
      expect(requestedUri.path, '/search');
      expect(requestedUri.queryParameters['countrycodes'], 'id');
      expect(requestedUri.queryParameters['limit'], '5');
      expect(first, hasLength(1));
      expect(first.single.label, 'Pasar Padang Panjang');
      expect(second, same(first));
    });

    test('error HTTP dan JSON rusak menjadi hasil kosong', () async {
      final httpError = WebGeocodingService(
        client: MockClient((_) async => http.Response('error', 503)),
      );
      final invalidJson = WebGeocodingService(
        client: MockClient((_) async => http.Response('bukan json', 200)),
      );

      expect(await httpError.reverseGeocode(-0.949, 100.354), isNull);
      expect(await httpError.search('Padang'), isEmpty);
      expect(await invalidJson.reverseGeocode(-0.949, 100.354), isNull);
      expect(await invalidJson.search('Padang'), isEmpty);
    });

    test('query kosong tidak mengirim request', () async {
      var requests = 0;
      final service = WebGeocodingService(
        client: MockClient((_) async {
          requests++;
          return http.Response('[]', 200);
        }),
      );

      expect(await service.search('   '), isEmpty);
      expect(requests, 0);
    });
  });
}
