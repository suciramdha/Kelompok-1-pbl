import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/utils/phone_validator.dart';

void main() {
  const requiredMessage = 'Nomor handphone wajib diisi.';
  const invalidMessage =
      'Nomor handphone tidak valid. Gunakan nomor Indonesia yang aktif.';

  group('validateIndonesianPhone nomor valid', () {
    test('menerima awalan 08', () {
      expect(validateIndonesianPhone('081234567890'), isNull);
    });

    test('menerima awalan +62', () {
      expect(validateIndonesianPhone('+6281234567890'), isNull);
    });

    test('menerima awalan 62', () {
      expect(validateIndonesianPhone('6281234567890'), isNull);
    });

    test('menerima awalan 8', () {
      expect(validateIndonesianPhone('81234567890'), isNull);
    });

    test(
      'menerima nomor berformat dengan spasi, tanda hubung, titik, kurung',
      () {
        expect(validateIndonesianPhone('0812-3456-7890'), isNull);
        expect(validateIndonesianPhone('+62 812 3456 7890'), isNull);
        expect(validateIndonesianPhone('0812.3456.7890'), isNull);
        expect(validateIndonesianPhone('(0812) 3456 7890'), isNull);
        expect(validateIndonesianPhone(' 081234567890 '), isNull);
      },
    );
  });

  group('validateIndonesianPhone nomor kosong', () {
    test('null, kosong, dan hanya spasi menghasilkan pesan wajib diisi', () {
      expect(validateIndonesianPhone(null), requiredMessage);
      expect(validateIndonesianPhone(''), requiredMessage);
      expect(validateIndonesianPhone('   '), requiredMessage);
    });
  });

  group('validateIndonesianPhone nomor tidak valid', () {
    test('terlalu pendek menghasilkan pesan tidak valid', () {
      expect(validateIndonesianPhone('0812345'), invalidMessage);
      expect(validateIndonesianPhone('812345'), invalidMessage);
    });

    test('mengandung huruf menghasilkan pesan tidak valid', () {
      expect(validateIndonesianPhone('0812abc567890'), invalidMessage);
      expect(validateIndonesianPhone('abcdefghij'), invalidMessage);
    });

    test('awalan bukan Indonesia menghasilkan pesan tidak valid', () {
      expect(validateIndonesianPhone('+14155552671'), invalidMessage);
      expect(validateIndonesianPhone('123456789012'), invalidMessage);
      expect(validateIndonesianPhone('+442071234567'), invalidMessage);
    });

    test('terlalu panjang menghasilkan pesan tidak valid', () {
      expect(validateIndonesianPhone('08123456789012345'), invalidMessage);
    });
  });
}
