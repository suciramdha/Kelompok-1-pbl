import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/qris/qris_generator.dart';
import 'package:lokuak/core/qris/qris_payload.dart';

import 'qris_payload_test.dart' show buildStatic;

const _pngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
    'hKmMIQAAAABJRU5ErkJggg==';

typedef CapturedCall = ({Uri endpoint, Map<String, Object?> body});

({QriskuGenerator generator, List<CapturedCall> calls}) buildGenerator(
  Future<String> Function(CapturedCall call) responder,
) {
  final calls = <CapturedCall>[];
  final generator = QriskuGenerator(
    post: (endpoint, body) {
      calls.add((endpoint: endpoint, body: body));
      return responder((endpoint: endpoint, body: body));
    },
  );
  return (generator: generator, calls: calls);
}

String successBody(String payload, {String? image}) => jsonEncode({
  'status': 'success',
  'message': 'QRIS berhasil dihasilkan',
  'data': {'qris_string': payload},
  'qris_base64': image ?? _pngBase64,
});

void main() {
  test(
    'mengirim payload yang benar dan mengembalikan QR terverifikasi',
    () async {
      final source = buildStatic();
      final generated = QrisPayload.withAmount(source, 42000);
      final harness = buildGenerator((_) async => successBody(generated));

      final result = await harness.generator.generate(
        staticPayload: source,
        amountRupiah: 42000,
      );

      expect(harness.calls.single.body['amount'], '42000');
      expect(harness.calls.single.body['qris_statis'], source);
      expect(result.payload, generated);
      expect(result.amountLabel, 'Rp 42.000');
      expect(result.pngBytes, isNotEmpty);
    },
  );

  test('memperbaiki tag 01 statis dari generator', () async {
    final source = buildStatic();
    final fields = QrisPayload.parse(
      QrisPayload.withAmount(source, 42000),
    ).map((field) => field.tag == '01' ? const QrisField('01', '11') : field);
    final body =
        '${QrisPayload.encode(fields.where((f) => f.tag != '63').toList())}6304';
    final stillStatic = '$body${QrisPayload.crcHex(body)}';
    final harness = buildGenerator((_) async => successBody(stillStatic));

    final result = await harness.generator.generate(
      staticPayload: source,
      amountRupiah: 42000,
    );

    expect(QrisPayload.valueOf(QrisPayload.parse(result.payload), '01'), '12');
  });

  test('menolak nominal yang dibulatkan generator', () async {
    final source = buildStatic();
    final rounded = QrisPayload.withAmount(source, 12501);
    final harness = buildGenerator((_) async => successBody(rounded));

    expect(
      () => harness.generator.generate(
        staticPayload: source,
        amountRupiah: 12500,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.invalid,
        ),
      ),
    );
  });

  test('meneruskan pesan error API', () async {
    final harness = buildGenerator(
      (_) async => jsonEncode({
        'status': 'error',
        'message': 'Jumlah dan QRIS Statis diperlukan',
      }),
    );

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      ),
      throwsA(
        isA<QrisException>()
            .having((error) => error.failure, 'failure', QrisFailure.api)
            .having(
              (error) => error.message,
              'message',
              'Jumlah dan QRIS Statis diperlukan',
            ),
      ),
    );
  });

  test('menolak respons tanpa payload untuk diverifikasi', () async {
    final harness = buildGenerator(
      (_) async => jsonEncode({'status': 'success', 'qris_base64': _pngBase64}),
    );

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.invalid,
        ),
      ),
    );
  });

  test('menolak gambar yang bukan PNG', () async {
    final harness = buildGenerator((_) async {
      return successBody(
        QrisPayload.withAmount(buildStatic(), 42000),
        image: base64Encode(utf8.encode('not a png')),
      );
    });

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.api,
        ),
      ),
    );
  });

  test('menolak payload statis kosong sebelum memanggil jaringan', () async {
    final harness = buildGenerator((_) async => '');

    expect(
      () => harness.generator.generate(staticPayload: '', amountRupiah: 42000),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.config,
        ),
      ),
    );
    expect(harness.calls, isEmpty);
  });

  test('menolak nominal nol', () async {
    final harness = buildGenerator((_) async => '');

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 0,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.invalid,
        ),
      ),
    );
    expect(harness.calls, isEmpty);
  });

  test('memetakan timeout menjadi kegagalan jaringan', () async {
    final harness = buildGenerator(
      (_) async => throw TimeoutException('timeout'),
    );

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.network,
        ),
      ),
    );
  });

  test('memetakan socket error menjadi kegagalan jaringan', () async {
    final harness = buildGenerator(
      (_) async => throw const SocketException('offline'),
    );

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.network,
        ),
      ),
    );
  });

  test('memetakan HTTP error', () async {
    final harness = buildGenerator(
      (_) async => throw const HttpException('boom'),
    );

    expect(
      () => harness.generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      ),
      throwsA(
        isA<QrisException>().having(
          (error) => error.failure,
          'failure',
          QrisFailure.http,
        ),
      ),
    );
  });
}
