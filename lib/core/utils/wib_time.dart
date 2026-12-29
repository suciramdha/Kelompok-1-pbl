/// Waktu Asia/Jakarta (WIB, UTC+7 tanpa daylight saving).
///
/// Timestamp dari server adalah instant UTC. Label transaksi harus selalu
/// WIB, bukan zona perangkat, supaya owner/kasir membaca jam yang sama
/// walau browser atau HP diatur ke zona lain.
DateTime toWib(DateTime value) => value.toUtc().add(const Duration(hours: 7));

const _monthShortNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Contoh: `29 Des 2026, 16.06` untuk instant 09.06 UTC.
String formatWibDateTimeLabel(DateTime value) {
  final wib = toWib(value);
  final hour = wib.hour.toString().padLeft(2, '0');
  final minute = wib.minute.toString().padLeft(2, '0');
  return '${wib.day} ${_monthShortNames[wib.month - 1]} ${wib.year}, '
      '$hour.$minute';
}
