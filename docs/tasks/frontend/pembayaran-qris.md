# Pembayaran QRIS

> Dokumen kerja untuk halaman Pembayaran QRIS. Token ada di
> [`DESIGN.md`](../../design/DESIGN.md); registry komponen ada di
> [`components.md`](../../design/components.md).

| Field | Nilai |
| --- | --- |
| Halaman | `Pembayaran QRIS` |
| Route | `/cart/payment` |
| File utama | `lib/features/payment/presentation/pages/qris_payment_page.dart` |
| Screen ID Stitch | — (tanpa desain Stitch; mengikuti pola layar existing) |
| Status | `done` |
| Mock | `lib/features/cart/presentation/mock/cart_mock.dart`, state lokal `_paid` |
| Terakhir diperbarui | `2026-12-03` |
| Referensi | [`DESIGN.md`](../../design/DESIGN.md), [`components.md`](../../design/components.md), [`design-to-code.md`](../../rules/design-to-code.md) |

Status `done`: implementasi, verifikasi statis, dan visual di HP fisik lulus.

---

## 1. Tujuan

Menampilkan QRIS dinamis bernominal total keranjang agar bisa dipindai langsung
dari aplikasi bank atau e-wallet pengguna. Nominal sudah terisi sehingga
pengguna tidak perlu mengetik ulang.

---

## 2. Scope

- Route top-level `/cart/payment`, dibuka dari `Pesan Sekarang` di Keranjang
  saat metode pembayaran `QRIS`.
- Generate payload dinamis lewat generator QRIS eksternal, lalu verifikasi
  ulang di klien sebelum QR ditampilkan.
- Nominal dari `cartProvider.total`; merchant `Lokuak Lesehan` (nama terdaftar
  pada payload), brand `Seblak Lokuak`.
- State: loading, error + `Coba Lagi`, siap (QR tampil), sukses lokal.
- CTA `Saya Sudah Bayar` hanya menandai state lokal.

---

## 3. Di luar scope

- Verifikasi pembayaran nyata, webhook, status lunas, dan riwayat transaksi.
- Pembuatan `OrderRecord`, checkout final, dan pengosongan keranjang.
- Countdown/kedaluwarsa QR: payload tidak punya masa berlaku.
- Layar pembayaran Tunai/COD; COD tetap memakai snackbar prototype.
- Frame Stitch/Figma baru; halaman ini tidak menyentuh Stitch.

Batasan saat ini: halaman masih memakai generator QRIS eksternal dari client.
Pada M5, QRIS statis outlet dibaca dari `outlets` dan status bayar menunggu
konfirmasi kasir; client tidak menyatakan lunas sendiri. Lihat
`docs/architecture/data-model.md` dan `docs/tasks/backend/README.md`.

---

## 4. Inventory (Gate 3)

| Screen | Section | Komponen desain | Token | Gambar | State | Interaksi |
| --- | --- | --- | --- | --- | --- | --- |
| `/cart/payment` | App bar | Judul + back | `surface`, `outline-variant` | ikon | default | back ke Keranjang |
| `/cart/payment` | Ringkasan | `QrisSummaryCard` + `AppBadge` | `primary`, `title-md`, `headline-lg` | ikon | siap/loading/error | — |
| `/cart/payment` | Kode QR | `QrisCard` | `surface-container-lowest`, `outline-variant` | PNG generator | siap | QR statis, tanpa zoom |
| `/cart/payment` | Status | `QrisLoadingState` / `QrisErrorState` / `QrisSuccessCard` | `primary`, `error-container`, `surface-container-low` | ikon | loading/error/sukses | `Coba Lagi`, `Kembali ke Beranda` |
| `/cart/payment` | Aksi bawah | `QrisActionBar` + `AppButton` | `primary`, `on-primary` | ikon | siap/sukses | `Saya Sudah Bayar` |

---

## 5. Component map (Gate 4)

| Komponen desain | Widget existing | Aksi | Path | Alasan |
| --- | --- | --- | --- | --- |
| Tombol | `AppButton` | `reuse` | `lib/core/ui/app_button.dart` | CTA, retry, dan kembali; hit target 48 |
| Pill status | `AppBadge` | `reuse` | `lib/core/ui/app_badge.dart` | Pill `QRIS` tone brand |
| Permukaan kartu | `CartCardSurface` | `reuse` (import lintas fitur) | `lib/features/cart/presentation/widgets/cart_section_card.dart` | Satu-satunya kartu putih existing; `AppCard` masih `rencana` |
| Ringkasan nominal | — | `create` | `lib/features/payment/presentation/widgets/qris_summary_card.dart` | Layout khusus total + badge + penanda otomatis |
| Kode QR | — | `create` | `lib/features/payment/presentation/widgets/qris_card.dart` | Butuh bidang putih, quiet zone, dan render tanpa tint |
| Loading/error | — | `create` | `lib/features/payment/presentation/widgets/` | `AppLoadingState`/`AppErrorState` masih `rencana` |
| Sukses | — | `create` | `lib/features/payment/presentation/widgets/qris_success_card.dart` | Konfirmasi lokal khusus alur ini |
| Bar aksi | — | `create` | `lib/features/payment/presentation/widgets/qris_action_bar.dart` | Pola `CartCheckoutBar`, baru dipakai satu layar |

Promosi `CartCardSurface` ke `shared/` belum dilakukan karena merupakan
refactor lintas fitur; dievaluasi saat fitur ketiga memakainya.

---

## 6. State & interaksi

| State | Trigger | Perilaku | Widget |
| --- | --- | --- | --- |
| Loading | Halaman dibuka / retry | Spinner + `Menyiapkan kode QRIS...` + nominal; `liveRegion` | `QrisLoadingState` |
| Siap | Generator sukses + verifikasi lolos | QR, nominal, merchant, instruksi scan, CTA aktif | `QrisCard` + `QrisActionBar` |
| Error | `QrisException` | Copy per failure + `Coba Lagi` (invalidate provider) | `QrisErrorState` |
| Sukses | Tap `Saya Sudah Bayar` | QR diganti konfirmasi mock + `Kembali ke Beranda` | `QrisSuccessCard` |
| Pressed/disabled | Interaksi tombol | Mengikuti `AppButton` | `AppButton` |

Tidak ada state kosong. Deep link dengan keranjang kosong jatuh ke state error
`invalid` karena nominal 0 ditolak generator.

---

## 7. Data & mock

- Sumber: `cartProvider` (`// MOCK ONLY`) untuk total; payload statis merchant
  di `lib/core/qris/qris_config.dart`.
- `qrisGeneratorProvider` → `QriskuGenerator` (dapat di-override test).
- `qrisResultProvider(amount)` → `FutureProvider.autoDispose.family`; retry
  otomatis dimatikan agar pemuatan ulang hanya lewat `Coba Lagi`.
- Generator: `lib/core/qris/qris_generator.dart`; verifikasi payload di
  `lib/core/qris/qris_payload.dart` (CRC, nominal, merchant, tag asing).
- Respons API: `status`, `message`, `data.qris_string`, `qris_base64`.
- Tidak ada database/backend/repository; tidak ada persistence state sukses.

---

## 8. Copy

| Lokasi | Copy |
| --- | --- |
| App bar | `Pembayaran QRIS` |
| Ringkasan | `Total Pembayaran`, `QRIS`, `Nominal sudah terisi otomatis` |
| Kartu QR | `Lokuak Lesehan`, `QRIS • Seblak Lokuak`, `Pindai dengan aplikasi bank atau e-wallet apa pun yang mendukung QRIS.` |
| Bantuan | `Setelah membayar, tekan Saya Sudah Bayar.` |
| CTA | `Saya Sudah Bayar` |
| Loading | `Menyiapkan kode QRIS...`, `Nominal {total}` |
| Error jaringan | `Tidak ada koneksi`, `Periksa koneksi internetmu, lalu coba lagi.` |
| Error generator | `Generator sedang bermasalah`, `Layanan pembuat kode QRIS sedang gangguan. Coba lagi beberapa saat lagi.` |
| Error verifikasi | `QRIS gagal diverifikasi`, `Kode QRIS yang diterima tidak cocok dengan nominal pembayaranmu. Coba lagi.` |
| Error konfigurasi | `QRIS belum dikonfigurasi`, `Kode QRIS merchant belum tersedia. Coba lagi nanti.` |
| Retry | `Coba Lagi` |
| Sukses | `Terima kasih!`, `Pembayaran QRIS sebesar {total} sudah kamu konfirmasi. Warung akan memeriksa pembayaranmu lebih dulu.`, `Pembayaran ke`, `Total pembayaran`, `Kembali ke Beranda` |

---

## 9. A11y & responsive

- [x] QR punya label `Kode QRIS pembayaran {total} untuk {merchant}`.
- [x] Status loading diumumkan (`liveRegion`); konfirmasi sukses `liveRegion`.
- [x] Touch target tombol ≥48.
- [x] Text scale 1.0–2.0 diuji di 320 dp tanpa overflow.
- [x] Lebar 390 dp dan landscape phone diuji.
- [x] Kontras mengikuti role token; tidak ada putih di `secondary-container`.
- [x] Konten scrollable, CTA di `SafeArea` bawah.
- [x] QR dirender `FilterQuality.none` tanpa tint/crop modul.

---

## 10. Acceptance

- [x] Route `/cart/payment` terbuka dari Keranjang saat metode QRIS.
- [x] QR dinamis tampil dengan nominal total keranjang.
- [x] Verifikasi payload menolak nominal/merchant yang tidak cocok.
- [x] State loading, error + retry, siap, dan sukses berfungsi.
- [x] Tidak ada countdown, order creation, atau pengosongan keranjang.
- [x] Tidak ada overflow di 320 dp, text scale 2.0, dan landscape.
- [x] Tidak ada dependency baru dan tidak ada perubahan theme.

---

## 11. Verifikasi

- [x] `dart format .` — bersih
- [x] `flutter analyze` — no issues
- [x] `flutter test` — lulus
- [x] `flutter run -d MZUWMZQO7H999LPJ` di HP fisik (vivo 1938, Android 12)
- [x] Layout 320×568 via widget test
- [x] Layout 390×844 via widget test
- [x] Text scale 1.3 dan 2.0 via widget test
- [x] Landscape phone via widget test
- [x] Visual akhir di HP fisik: loading, QR siap, sukses, dan entry dari Keranjang
- [x] Gambar remote dan fallback — tidak ada gambar remote; QR dari bytes

---

## 12. Catatan & pertanyaan

- Generator eksternal tidak memvalidasi input dan mengembalikan tag `01=11`;
  klien memperbaiki ke `12`, menghitung ulang CRC, dan menolak nominal yang
  tidak sama. Jangan menghapus verifikasi ini.
- Label `data.qris_string` tidak ada di dokumentasi API; jika hilang, layar
  menolak menampilkan QR yang tidak terverifikasi.
- Payload QRIS statis merchant tersimpan di repo. Bukan rahasia, tetapi bila
  repo publik, siapa pun bisa memakai QR tersebut untuk membayar ke merchant.
- Cross-feature import `CartCardSurface` diterima sementara; promosikan ke
  `lib/shared/widgets/` bila fitur ketiga memakainya.
- Status otomatis setelah bayar ditunda. Jalur yang dipilih bila dilanjutkan:
  payment gateway QRIS + backend webhook + `order_id`; bukan generator statis
  ini. Sampai itu ada, konfirmasi tetap manual.
