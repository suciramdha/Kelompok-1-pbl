import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/qris/qris_payload.dart';

/// Payload uji, bukan QRIS merchant sungguhan.
String buildStatic({String indicator = '11', String name = 'SEBLAK LOKUAK'}) {
  final fields = [
    const QrisField('00', '01'),
    QrisField('01', indicator),
    const QrisField('26', '0015COM.EXAMPLE.WWW0118936000000000000000'),
    const QrisField('52', '5812'),
    const QrisField('53', '360'),
    const QrisField('58', 'ID'),
    QrisField('59', name),
    const QrisField('60', 'BANDUNG'),
    const QrisField('61', '40123'),
  ];
  final body = '${QrisPayload.encode(fields)}6304';
  return '$body${QrisPayload.crcHex(body)}';
}

void main() {
  group('crc16', () {
    test('cocok dengan contoh resmi EMVCo', () {
      const body =
          '00020101021229300012D156000000000510A93FO3230Q31280012D1560000'
          '0001030812345678520441115802CN5914BEST TRANSPORT6007BEIJING6420000'
          '2ZH0104最佳运输0202北京540523.7253031565502016233030412340603***0708'
          'A60086670902ME91320016A0112233449988770708123456786304';
      expect(QrisPayload.crcHex(body), 'A13A');
    });
  });

  group('parse', () {
    test('roundtrip encode/parse', () {
      final payload = buildStatic();
      final fields = QrisPayload.parse(payload);
      expect(QrisPayload.encode(fields), payload);
      expect(QrisPayload.valueOf(fields, '01'), '11');
    });

    test('menolak payload terpotong', () {
      expect(
        () => QrisPayload.parse('00020101'),
        throwsA(isA<QrisFormatException>()),
      );
    });
  });

  group('validateStatic', () {
    test('menerima payload valid', () {
      expect(() => QrisPayload.validateStatic(buildStatic()), returnsNormally);
    });

    test('menolak CRC salah', () {
      final payload = buildStatic();
      final broken = '${payload.substring(0, payload.length - 4)}0000';
      expect(
        () => QrisPayload.validateStatic(broken),
        throwsA(isA<QrisFormatException>()),
      );
    });

    test('menolak payload tanpa data merchant', () {
      final fields = [
        const QrisField('00', '01'),
        const QrisField('01', '11'),
        const QrisField('58', 'ID'),
        const QrisField('59', 'TOKO'),
      ];
      final body = '${QrisPayload.encode(fields)}6304';
      final payload = '$body${QrisPayload.crcHex(body)}';
      expect(
        () => QrisPayload.validateStatic(payload),
        throwsA(isA<QrisFormatException>()),
      );
    });
  });

  group('withAmount', () {
    test('mengubah indikator, menambah nominal, dan CRC tetap valid', () {
      final dynamicQris = QrisPayload.withAmount(buildStatic(), 42000);
      final fields = QrisPayload.parse(dynamicQris);

      expect(QrisPayload.valueOf(fields, '01'), '12');
      expect(QrisPayload.valueOf(fields, '54'), '42000');
      expect(() => QrisPayload.validateStatic(dynamicQris), returnsNormally);
    });

    test('membuang tag tip dan nominal lama', () {
      final base = buildStatic();
      final body =
          '${QrisPayload.encode([...QrisPayload.parse(base).where((f) => f.tag != '63'), const QrisField('55', '01'), const QrisField('54', '999')])}6304';
      final withTip = '$body${QrisPayload.crcHex(body)}';

      final result = QrisPayload.parse(QrisPayload.withAmount(withTip, 15000));
      expect(QrisPayload.valueOf(result, '55'), isNull);
      expect(QrisPayload.valueOf(result, '54'), '15000');
    });

    test('menolak nominal nol', () {
      expect(
        () => QrisPayload.withAmount(buildStatic(), 0),
        throwsA(isA<QrisFormatException>()),
      );
    });
  });

  group('ensureDynamic', () {
    test('memperbaiki tag 01 statis dan menghitung ulang CRC', () {
      final staticQris = buildStatic();
      final patched = QrisPayload.ensureDynamic(staticQris);

      expect(QrisPayload.valueOf(QrisPayload.parse(patched), '01'), '12');
      expect(() => QrisPayload.validateStatic(patched), returnsNormally);
    });
  });

  group('assertMatches', () {
    test('menerima hasil yang sah', () {
      final source = buildStatic();
      final generated = QrisPayload.withAmount(source, 42000);
      expect(
        () => QrisPayload.assertMatches(
          source: source,
          generated: generated,
          amountRupiah: 42000,
        ),
        returnsNormally,
      );
    });

    test('menolak nominal berbeda (bug pembulatan generator)', () {
      final source = buildStatic();
      final generated = QrisPayload.withAmount(source, 12501);
      expect(
        () => QrisPayload.assertMatches(
          source: source,
          generated: generated,
          amountRupiah: 12500,
        ),
        throwsA(isA<QrisFormatException>()),
      );
    });

    test('menolak merchant yang berubah', () {
      final source = buildStatic();
      final tampered = QrisPayload.withAmount(
        buildStatic(name: 'SEBLAK LAINXX'),
        42000,
      );
      expect(
        () => QrisPayload.assertMatches(
          source: source,
          generated: tampered,
          amountRupiah: 42000,
        ),
        throwsA(isA<QrisFormatException>()),
      );
    });
  });
}
