/// Kegagalan domain yang dipetakan repository dari error Supabase.
///
/// Widget hanya melihat tipe ini, bukan pesan mentah Postgres/Auth. Copy yang
/// ditampilkan ke pengguna ditentukan di layer presentasi, kecuali
/// [CheckoutFailed] yang membawa pesan aman hasil pemetaan kode stabil
/// server agar quote dan pembuatan pesanan memakai kata yang sama.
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

/// Nilai unik berubah bersamaan dengan operasi lain.
///
/// Slug katalog dibuat server, jadi konflik unik tidak lagi berarti owner
/// harus mengganti slug manual.
final class ConcurrentDataConflict extends AppFailure {
  const ConcurrentDataConflict();
}

/// Menu tersimpan, tetapi sebagian tautan opsi belum berhasil disimpan.
final class OwnerPartialSaveFailure extends AppFailure {
  const OwnerPartialSaveFailure(this.menuId, {this.imageUrl});

  final String menuId;

  /// URL foto final yang sudah tersimpan di menu, bila ada.
  ///
  /// Form memakainya agar menekan Simpan lagi tidak mengupload draft yang
  /// sama untuk kedua kalinya.
  final String? imageUrl;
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

/// Kontrak backend untuk aksi ini belum tersedia di environment aktif.
final class BackendUnavailable extends AppFailure {
  const BackendUnavailable();
}

/// Checkout ditolak aturan server, dengan pesan Indonesia siap tampil.
final class CheckoutFailed extends AppFailure {
  const CheckoutFailed(this.message);

  final String message;
}

/// Petakan pesan stabil RPC checkout ke kegagalan domain.
///
/// Mengembalikan `null` untuk pesan di luar kontrak supaya repository tetap
/// memetakan error lain dari kode Postgres-nya. Pesan mentah server tidak
/// pernah diteruskan ke pengguna.
AppFailure? checkoutFailureForServerMessage(String message) {
  return switch (message) {
    'auth_required' => const AuthRequired(),
    'fulfillment_required' => const CheckoutFailed(
      'Pilih delivery atau pick up terlebih dahulu.',
    ),
    'cart_empty' => const CheckoutFailed(
      'Keranjang masih kosong. Pilih menu terlebih dahulu.',
    ),
    'outlet_not_configured' => const CheckoutFailed(
      'Warung belum siap menerima pesanan. Coba lagi nanti.',
    ),
    'delivery_disabled' => const CheckoutFailed(
      'Delivery belum tersedia. Pilih pick up untuk melanjutkan.',
    ),
    'outlet_closed' => const CheckoutFailed(
      'Warung sedang tutup. Pesanan baru belum bisa dibuat, coba lagi '
      'saat warung buka.',
    ),
    'address_required' => const CheckoutFailed(
      'Pilih alamat pengantaran terlebih dahulu.',
    ),
    'address_not_found' => const CheckoutFailed(
      'Alamat pengantaran tidak ditemukan. Pilih alamat lain.',
    ),
    'location_missing' => const CheckoutFailed(
      'Lokasi warung atau alamat belum lengkap, jadi ongkir belum bisa '
      'dihitung. Pilih alamat lain atau pick up.',
    ),
    'delivery_out_of_range' => const CheckoutFailed(
      'Alamat di luar jangkauan pengantaran. Pilih alamat lain atau '
      'pick up.',
    ),
    'menu_not_found' => const CheckoutFailed(
      'Ada menu di keranjang yang sudah tidak tersedia. Hapus menu '
      'tersebut lalu coba lagi.',
    ),
    'menu_unavailable' => const CheckoutFailed(
      'Ada menu di keranjang yang sedang tidak tersedia. Hapus menu '
      'tersebut lalu coba lagi.',
    ),
    'invalid_quantity' => const CheckoutFailed(
      'Jumlah menu tidak valid. Periksa kembali keranjangmu.',
    ),
    'invalid_option' => const CheckoutFailed(
      'Ada pilihan menu yang tidak valid. Periksa kembali keranjangmu.',
    ),
    'option_not_available' => const CheckoutFailed(
      'Ada pilihan menu yang sedang tidak tersedia. Periksa kembali '
      'keranjangmu.',
    ),
    'menu_stock_insufficient' => const CheckoutFailed(
      'Stok menu di keranjang tidak cukup. Kurangi jumlahnya atau hapus '
      'menu tersebut lalu coba lagi.',
    ),
    'topping_stock_insufficient' => const CheckoutFailed(
      'Stok topping tidak cukup. Ubah pilihan topping lalu coba lagi.',
    ),
    'invalid_option_quantity' => const CheckoutFailed(
      'Jumlah pilihan menu tidak valid. Periksa kembali keranjangmu.',
    ),
    'checkout_idempotency_conflict' => const CheckoutFailed(
      'Checkout ini sudah pernah dikirim dengan isi berbeda. Periksa '
      'pesananmu sebelum mencoba lagi.',
    ),
    'client_request_id_required' => const CheckoutFailed(
      'Checkout belum bisa diproses. Muat ulang halaman lalu coba lagi.',
    ),
    _ => null,
  };
}
