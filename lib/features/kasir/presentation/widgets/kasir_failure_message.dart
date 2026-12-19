import '../../../../core/errors/app_failure.dart';

/// Copy pengguna untuk kegagalan domain pada aksi kasir.
String kasirFailureMessage(Object error) {
  if (error is! AppFailure) return 'Terjadi kesalahan. Coba lagi.';
  return switch (error) {
    AuthRequired() => 'Sesi berakhir. Masuk kembali untuk melanjutkan.',
    PermissionDenied() => 'Akun ini tidak memiliki izin untuk aksi tersebut.',
    NotFound() => 'Pesanan tidak ditemukan. Muat ulang dashboard.',
    ValidationFailed() => 'Pesanan tidak bisa diperbarui pada status saat ini.',
    NetworkFailure() =>
      'Tidak dapat terhubung. Periksa internet lalu coba lagi.',
    BackendUnavailable() =>
      'Backend pembayaran pickup belum diterapkan di environment ini. '
          'Pesanan belum ditandai lunas.',
    _ => 'Terjadi kesalahan. Coba lagi.',
  };
}
