import 'package:flutter_test/flutter_test.dart';
import 'package:lokuak/core/errors/app_failure.dart';
import 'package:lokuak/features/outlet/domain/entities/outlet_hours.dart';

void main() {
  group('OutletHours.statusAt', () {
    const hours = OutletHours();

    test('sebelum buka tutup dan buka lagi 10.00 WIB', () {
      final status = hours.statusAt(DateTime.utc(2026, 12, 29, 2, 59));

      expect(status.isOpen, isFalse);
      expect(status.label, 'Tutup, buka lagi 10.00');
      expect(status.nextChangeAt, DateTime.utc(2026, 12, 29, 3));
    });

    test('tepat jam buka sudah buka', () {
      final status = hours.statusAt(DateTime.utc(2026, 12, 29, 3));

      expect(status.isOpen, isTrue);
      expect(status.label, 'Buka sampai 22.00');
      expect(status.nextChangeAt, DateTime.utc(2026, 12, 29, 15));
    });

    test('sebelum tutup masih buka dan tepat tutup sudah tutup', () {
      expect(hours.statusAt(DateTime.utc(2026, 12, 29, 14, 59)).isOpen, isTrue);
      expect(hours.statusAt(DateTime.utc(2026, 12, 29, 15)).isOpen, isFalse);
    });

    test('tutup lewat tengah malam', () {
      const overnight = OutletHours(
        openingTime: OutletClockTime(16, 0),
        closingTime: OutletClockTime(1, 0),
      );

      expect(
        overnight.statusAt(DateTime.utc(2026, 12, 29, 17, 30)).isOpen,
        isTrue,
      );
      expect(
        overnight.statusAt(DateTime.utc(2026, 12, 29, 18)).isOpen,
        isFalse,
      );
      expect(
        overnight.statusAt(DateTime.utc(2026, 12, 29, 8, 59)).isOpen,
        isFalse,
      );
      expect(overnight.statusAt(DateTime.utc(2026, 12, 29, 9)).isOpen, isTrue);
    });

    test('jam sama berarti buka 24 jam', () {
      const allDay = OutletHours(
        openingTime: OutletClockTime(10, 0),
        closingTime: OutletClockTime(10, 0),
      );
      final status = allDay.statusAt(DateTime.utc(2026, 12, 29, 20));

      expect(status.isOpen, isTrue);
      expect(status.label, 'Buka 24 jam');
      expect(status.nextChangeAt, isNull);
    });

    test('tutup sementara menang atas jadwal', () {
      const closed = OutletHours(temporarilyClosed: true);
      final status = closed.statusAt(DateTime.utc(2026, 12, 29, 5));

      expect(status.isOpen, isFalse);
      expect(status.label, 'Tutup sementara');
      expect(status.nextChangeAt, isNull);
    });
  });

  test('OutletClockTime memvalidasi format 24 jam presisi menit', () {
    expect(OutletClockTime.tryParse('10:00'), const OutletClockTime(10, 0));
    expect(OutletClockTime.tryParse('22:00:00'), const OutletClockTime(22, 0));
    expect(OutletClockTime.tryParse('24:00'), isNull);
    expect(OutletClockTime.tryParse('10:60'), isNull);
    expect(OutletClockTime.tryParse('10:00:30'), isNull);
    expect(OutletClockTime.tryParse('pagi'), isNull);
  });

  test('error outlet_closed diterjemahkan ramah', () {
    final failure = checkoutFailureForServerMessage('outlet_closed');

    expect(failure, isA<CheckoutFailed>());
    expect(
      (failure! as CheckoutFailed).message,
      contains('Warung sedang tutup'),
    );
  });
}
