/// Kegagalan domain yang dipetakan repository dari error Supabase.
///
/// Widget hanya melihat tipe ini, bukan pesan mentah Postgres/Auth. Copy yang
/// ditampilkan ke pengguna ditentukan di layer presentasi.
sealed class AppFailure implements Exception {
  const AppFailure();
}

/// Sesi tidak ada; aksi membutuhkan login.
final class AuthRequired extends AppFailure {
  const AuthRequired();
}

/// Email/password salah.
final class AuthenticationFailed extends AppFailure {
  const AuthenticationFailed();
}

/// Akun dibuat tetapi masih menunggu konfirmasi email.
final class EmailNotConfirmed extends AppFailure {
  const EmailNotConfirmed();
}

/// Email sudah terdaftar.
final class AccountExists extends AppFailure {
  const AccountExists();
}

/// Username sudah dipakai akun lain.
final class UsernameTaken extends AppFailure {
  const UsernameTaken();
}

/// Input tidak memenuhi aturan validasi server.
final class ValidationFailed extends AppFailure {
  const ValidationFailed();
}

/// RLS menolak operasi.
final class PermissionDenied extends AppFailure {
  const PermissionDenied();
}

/// Baris yang diminta tidak ada.
final class NotFound extends AppFailure {
  const NotFound();
}

/// Jaringan gagal atau server tidak dapat dihubungi.
final class NetworkFailure extends AppFailure {
  const NetworkFailure();
}

/// Error lain yang belum dipetakan.
final class UnknownFailure extends AppFailure {
  const UnknownFailure();
}
