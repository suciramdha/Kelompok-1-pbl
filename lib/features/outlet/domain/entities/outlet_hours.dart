/// Jam operasional harian outlet.
///
/// Outlet buka setiap hari. Bila jam tutup lebih kecil dari jam buka,
/// rentangnya melewati tengah malam. Bila keduanya sama, outlet buka
/// 24 jam. [temporarilyClosed] selalu menang atas jadwal.
class OutletHours {
  const OutletHours({
    this.openingTime = const OutletClockTime(10, 0),
    this.closingTime = const OutletClockTime(22, 0),
    this.temporarilyClosed = false,
    this.timezone = 'Asia/Jakarta',
  });

  final OutletClockTime openingTime;
  final OutletClockTime closingTime;
  final bool temporarilyClosed;

  /// Zona yang dipakai server. Saat ini hanya Asia/Jakarta yang didukung.
  final String timezone;

  bool get isOpen24Hours => openingTime == closingTime;

  String get scheduleLabel => isOpen24Hours
      ? 'Buka 24 jam setiap hari'
      : 'Setiap hari ${openingTime.label}–${closingTime.label} WIB';

  /// Evaluasi jadwal untuk fake repository dan pratinjau owner.
  ///
  /// Status produksi pelanggan/kasir datang dari RPC server; fungsi ini
  /// hanya cerminan aturan yang sama untuk test. Asia/Jakarta tetap UTC+7
  /// dan tidak memakai daylight saving.
  OutletStatus statusAt(DateTime instant) {
    final serverNow = instant.toUtc();
    final local = serverNow.add(const Duration(hours: 7));
    final minute = local.hour * 60 + local.minute;
    final opening = openingTime.minutes;
    final closing = closingTime.minutes;

    final open =
        !temporarilyClosed &&
        (isOpen24Hours ||
            (opening < closing
                ? minute >= opening && minute < closing
                : minute >= opening || minute < closing));

    DateTime? nextChange;
    if (!temporarilyClosed && !isOpen24Hours) {
      final localDate = DateTime.utc(local.year, local.month, local.day);
      DateTime localAt(int dayOffset, OutletClockTime time) {
        return localDate
            .add(Duration(days: dayOffset, minutes: time.minutes))
            .subtract(const Duration(hours: 7));
      }

      if (open) {
        if (opening < closing) {
          nextChange = localAt(0, closingTime);
        } else {
          nextChange = minute >= opening
              ? localAt(1, closingTime)
              : localAt(0, closingTime);
        }
      } else {
        nextChange = minute < opening
            ? localAt(0, openingTime)
            : localAt(1, openingTime);
      }
    }

    return OutletStatus(
      hours: this,
      isOpen: open,
      serverNow: serverNow,
      nextChangeAt: nextChange,
    );
  }
}

/// Jam dinding outlet tanpa tanggal, presisi menit.
class OutletClockTime {
  const OutletClockTime(this.hour, this.minute)
    : assert(hour >= 0 && hour <= 23),
      assert(minute >= 0 && minute <= 59);

  final int hour;
  final int minute;

  int get minutes => hour * 60 + minute;

  String get label =>
      '${hour.toString().padLeft(2, '0')}.'
      '${minute.toString().padLeft(2, '0')}';

  /// Nilai untuk kolom `time` Postgres dan input owner.
  String get databaseValue =>
      '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}:00';

  static OutletClockTime? tryParse(String value) {
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?$')
        .firstMatch(value.trim());
    if (match == null) return null;
    // Jadwal owner presisi menit; detik selain 00 tidak diterima diam-diam.
    if (match.group(3) != null && match.group(3) != '00') return null;
    return OutletClockTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OutletClockTime && hour == other.hour && minute == other.minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

/// Status outlet yang dihitung server pada [serverNow].
class OutletStatus {
  const OutletStatus({
    required this.hours,
    required this.isOpen,
    required this.serverNow,
    this.nextChangeAt,
  });

  final OutletHours hours;
  final bool isOpen;
  final DateTime serverNow;
  final DateTime? nextChangeAt;

  String get label {
    if (hours.temporarilyClosed) return 'Tutup sementara';
    if (hours.isOpen24Hours) return 'Buka 24 jam';
    return isOpen
        ? 'Buka sampai ${hours.closingTime.label}'
        : 'Tutup, buka lagi ${hours.openingTime.label}';
  }

  String get detailLabel {
    if (hours.temporarilyClosed) {
      return 'Pesanan baru belum bisa dibuat. Pesanan yang sudah masuk '
          'tetap diproses.';
    }
    return hours.scheduleLabel;
  }
}
