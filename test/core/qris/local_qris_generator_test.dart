import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/qris/local_qris_generator.dart';
import 'package:lokuak/core/qris/qris_generator.dart';
import 'package:lokuak/core/qris/qris_payload.dart';

import 'qris_payload_test.dart' show buildStatic;

class _StubGenerator implements QrisGenerator {
  _StubGenerator(this._result) : calls = 0;

  final QrisResult Function()? _result;
  int calls;

  @override
  Future<QrisResult> generate({
    required String staticPayload,
    required int amountRupiah,
  }) async {
    calls += 1;
    final result = _result?.call();
    if (result != null) return result;
    throw const QrisException(QrisFailure.http, 'Server membalas 302');
  }
}

QrisResult _result(int amount) => QrisResult(
  payload: 'payload-primary',
  pngBytes: Uint8List.fromList([1, 2, 3]),
  amountRupiah: amount,
  amountLabel: 'Rp $amount',
);

void main() {
  group('LocalQrisGenerator', () {
    test('membuat payload dinamis dan PNG lokal yang valid', () async {
      final source = buildStatic();

      final result = await const LocalQrisGenerator().generate(
        staticPayload: source,
        amountRupiah: 42000,
      );

      final fields = QrisPayload.parse(result.payload);
      expect(QrisPayload.valueOf(fields, '01'), '12');
      expect(QrisPayload.valueOf(fields, '54'), '42000');
      expect(
        () => QrisPayload.assertMatches(
          source: source,
          generated: result.payload,
          amountRupiah: 42000,
        ),
        returnsNormally,
      );
      expect(result.amountLabel, 'Rp 42.000');
      // Signature PNG: 89 50 4E 47.
      expect(result.pngBytes.take(4), [0x89, 0x50, 0x4E, 0x47]);
    });

    test('menolak payload statis dengan CRC salah', () async {
      final payload = buildStatic();
      final broken = '${payload.substring(0, payload.length - 4)}0000';

      await expectLater(
        const LocalQrisGenerator().generate(
          staticPayload: broken,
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

    test('menolak payload statis kosong', () async {
      await expectLater(
        const LocalQrisGenerator().generate(
          staticPayload: '',
          amountRupiah: 42000,
        ),
        throwsA(
          isA<QrisException>().having(
            (error) => error.failure,
            'failure',
            QrisFailure.config,
          ),
        ),
      );
    });
  });

  group('FallbackQrisGenerator', () {
    test(
      'memakai primary bila berhasil dan tidak menyentuh fallback',
      () async {
        final primary = _StubGenerator(() => _result(42000));
        final fallback = _StubGenerator(null);
        final generator = FallbackQrisGenerator(primary, fallback);

        final result = await generator.generate(
          staticPayload: buildStatic(),
          amountRupiah: 42000,
        );

        expect(result.payload, 'payload-primary');
        expect(primary.calls, 1);
        expect(fallback.calls, 0);
      },
    );

    test('beralih ke fallback lokal bila primary gagal', () async {
      final primary = _StubGenerator(null);
      final generator = FallbackQrisGenerator(
        primary,
        const LocalQrisGenerator(),
      );

      final result = await generator.generate(
        staticPayload: buildStatic(),
        amountRupiah: 42000,
      );

      expect(primary.calls, 1);
      expect(result.payload, isNot('payload-primary'));
      expect(
        QrisPayload.valueOf(QrisPayload.parse(result.payload), '54'),
        '42000',
      );
    });

    test('melempar error primary bila keduanya gagal', () async {
      final generator = FallbackQrisGenerator(
        _StubGenerator(null),
        _StubGenerator(null),
      );

      await expectLater(
        generator.generate(staticPayload: buildStatic(), amountRupiah: 42000),
        throwsA(
          isA<QrisException>()
              .having((error) => error.failure, 'failure', QrisFailure.http)
              .having(
                (error) => error.message,
                'message',
                'Server membalas 302',
              ),
        ),
      );
    });
  });
}
