# Tasks — Seblak Lokuak

> Index pekerjaan frontend dan backend. Detail per halaman/milestone ada di
> folder masing-masing. Changelog tunggal proyek ada di §Perubahan.

**Stack:** Flutter + Supabase. **Platform produk:** Android/iOS handphone;
web hanya development lokal.
**Status:** aplikasi nyata, pilot pickup-only.

---

## Dokumen acuan

| Dokumen | Isi |
| --- | --- |
| [`AGENTS.md`](../../AGENTS.md) | Kontrak kerja, aturan non-negosiabel, DoD |
| [`docs/architecture/README.md`](../architecture/README.md) | Role, alur, environment, batasan |
| [`docs/architecture/data-model.md`](../architecture/data-model.md) | Tabel, RLS, RPC, snapshot |
| [`docs/rules/backend.md`](../rules/backend.md) | Migrasi, RLS, trigger, secrets |
| [`docs/rules/design-to-code.md`](../rules/design-to-code.md) | Gate 1–7 dan verifikasi |
| [`docs/rules/flutter.md`](../rules/flutter.md) | Aturan implementasi Flutter |
| [`docs/rules/reuse.md`](../rules/reuse.md) | Reuse/compose/extend/create |
| [`docs/design/DESIGN.md`](../design/DESIGN.md) | Token dan spesifikasi visual |
| [`docs/design/components.md`](../design/components.md) | Registry komponen |

---

## Struktur

| Folder | Isi |
| --- | --- |
| [`frontend/`](frontend/README.md) | Satu file per halaman + template |
| [`backend/`](backend/README.md) | Milestone M0–M7 |

---

## Status

| Status | Arti |
| --- | --- |
| `todo` | Belum dikerjakan |
| `in-progress` | Sedang dikerjakan atau menunggu verifikasi |
| `blocked` | Menunggu keputusan, desain, atau dependency |
| `done` | Implementasi dan verifikasi utama lulus; follow-up dicatat |

Status halaman frontend ada di [`frontend/README.md`](frontend/README.md).
Status milestone backend ada di [`backend/README.md`](backend/README.md).

---

## Aturan isi

- Satu halaman satu file; nama file kebab-case Indonesia.
- Taut ke `DESIGN.md` dan `components.md`; **jangan menyalin** nilai token.
- Taut ke `AGENTS.md` dan `docs/rules/*`; **jangan menyalin** aturan.
- Jangan mengarang section, state, copy, atau gambar. Tulis `TBD` dan tanyakan.
- Mock wajib ditandai `// MOCK ONLY` di kode dan dicatat di dokumen.
- Halaman yang masih memakai mock ditandai di dokumennya; migrasi ke Supabase
  mengikuti milestone backend.
- Dokumen ini tidak menggantikan laporan Gate 7.

---

## Verifikasi minimum

```bash
dart format .
flutter analyze
flutter test
flutter run -d <device-id>
```

Untuk perubahan skema: `supabase db push --remote` ke `dev` + query verifikasi
di `data-model.md` §Verifikasi. Agent tidak menjalankan operasi tulis ke `prod`.

`flutter run` dijalankan di HP fisik pengguna via USB debugging. **JANGAN**
menyalakan emulator Android tanpa izin eksplisit pengguna. Jangan memakai
`flutter build apk` untuk verifikasi rutin.

Matriks layout dan checklist lengkap ada di
[`docs/rules/design-to-code.md`](../rules/design-to-code.md) Gate 6.

---

## Perubahan

Changelog tunggal proyek. Hanya mencatat milestone; revisi konten diperbarui di
tempat.

| Tanggal | Perubahan |
| --- | --- |
| 2026-11-21 | Setup awal: struktur docs, template halaman, komponen inti, dan Beranda |
| 2026-11-21 | Baseline Material 3 sementara |
| 2026-11-21 | Frontend-only + kebijakan remote image + `AppNetworkImage` |
| 2026-11-21 | Dokumen dipindah ke `docs/design` dan dipangkas |
| 2026-11-21 | Theme Seblak Lokuak dari audit Stitch + screen inventory |
| 2026-11-21 | Fondasi UI + Beranda (hero, grid Cemilan, kartu tap-only) |
| 2026-11-21 | Detail Menu Mie Rawit (hero, spice, topping, note, bottom bar) + verifikasi |
| 2026-11-22 | Semua menu (kecuali Seblak Prasmanan) membuka Detail Menu |
| 2026-11-22 | Kustomisasi Seblak Prasmanan diimplementasikan: kuah, pedas, topping, catatan, bottom bar, route guard |
| 2026-11-22 | Counter qty tanpa background + hit target 32 (Flutter) + harga/tombol + satu parent di Kustomisasi; label Total Racikan diperbesar |
| 2026-11-22 | Validasi racikan wajib tanpa default selection (kuah/pedas/suhu) + minimal 1 topping di Kustomisasi |
| 2026-11-22 | Profil diimplementasikan (kartu akun ringkas, favorit, Preferensi, Lainnya, toggle notifikasi) + revisi Stitch |
| 2026-11-22 | Keranjang & Checkout diimplementasikan (line item, alamat, catatan driver, pembayaran, ringkasan, sticky checkout) + revisi Stitch |
| 2026-11-22 | Keranjang: tombol `−` pada qty 1 membuka dialog konfirmasi hapus item |
| 2026-11-22 | Keranjang: catatan item dapat diedit lewat drawer textarea borderless (Flutter) |
| 2026-11-24 | Edit Profil diimplementasikan: route `/profile/edit`, form identitas + validasi, kartu alamat, `AppTextField`/`AppBadge`, state profil in-memory |
| 2026-11-24 | Keranjang dimulai kosong: seed item dihapus; Home sticky bar mengikuti state kosong |
| 2026-11-30 | Keranjang: item menampilkan pilihan per baris (pedas/topping/suhu/kuah), foto di kanan, `Edit` membuka Detail/Kustomisasi terisi dan memperbarui item yang sama |
| 2026-11-30 | Keranjang: opsi pengambilan Delivery/Pick Up; default belum dipilih, ongkir hanya muncul saat Delivery |
| 2026-11-30 | Pesanan diimplementasikan: sections aktif/riwayat, kartu item 3+N, pencarian, batalkan, pesan lagi, badge nav dinamis |
| 2026-12-03 | Pesanan: filter `Semua/Dalam Proses/Selesai/Dibatalkan` + count aktif |
| 2026-12-03 | Detail Pesanan diimplementasikan: status card + timeline pickup/delivery, rincian belanja lengkap, aksi status, state tidak ditemukan |
| 2026-12-03 | Pembayaran QRIS dinamis diimplementasikan: route `/cart/payment`, generator QRIS eksternal, state loading/siap/error/sukses |
| 2026-12-03 | Kelola Alamat diimplementasikan: daftar/tambah/ubah/hapus, alamat utama, peta OSM + lokasi saat ini + pencarian, integrasi Profil/Edit Profil/Keranjang |
| 2026-12-09 | Scope berubah menjadi aplikasi nyata full-stack: Supabase, 3 role (user/kasir/owner), satu outlet, pilot pickup-only |
| 2026-12-09 | Kontrak backend, arsitektur, data model, dan milestone M0–M6 didokumentasikan |
| 2026-12-09 | M0 selesai: scaffold Supabase, dependency `supabase_flutter`, client config dari `--dart-define`, dan pemisahan `.env` |
| 2026-12-09 | M1 selesai: skema, RLS, trigger, RPC, seed katalog + outlet, dan 5 query verifikasi dev |
| 2026-12-09 | M2 diimplementasikan: Supabase Auth, sheet Masuk/Daftar, deferred intent, redirect per role, profil dari `profiles` |
| 2026-12-09 | M3 diimplementasikan: katalog dari Supabase lewat `CatalogRepository`, Beranda/Detail Menu/Kustomisasi tanpa mock, state habis, seed tag + override opsi |
| 2026-12-09 | M4 selesai: cart & alamat dari Supabase (`cart_lines`, `menu_unit_price`, trigger alamat utama), repository + provider async, mock pindah ke fixture test |
| 2026-12-10 | Dashboard Kasir POS diimplementasikan: route `/kasir`, papan pesanan realtime dari Supabase lewat `KasirRepository` (konfirmasi pembayaran + ubah status via RPC), kartu pesanan kasir; M6 kasir dikerjakan untuk dashboard ini saja, layar kasir lain dan owner/menu belum dikerjakan |
| 2026-12-10 | M7 Layar Owner ditetapkan sebagai milestone tersendiri: CRUD menu/opsi/kategori, tandai habis, ringkasan harian; status `blocked` menunggu design Stitch owner disetujui pengguna |
| 2026-12-14 | Dev run tanpa flag: konfigurasi Supabase dev dari asset lokal gitignored; release/CI tetap memakai dart-define |
| 2026-12-14 | Login wajib di awal aplikasi: halaman Login/Register dari Stitch (`/login`, `/register`) dengan redirect sesi di router; Google dan Lupa Password tampil nonaktif |
| 2026-12-14 | Halaman Pesanan Kasir diimplementasikan: route `/kasir/orders`, semua tanggal termasuk dibatalkan, pencarian + filter operasional, detail dari daftar penuh; kasir tetap tidak bisa membatalkan pesanan |
| 2026-12-16 | Halaman Riwayat Kasir diimplementasikan: route `/kasir/history`, pesanan selesai/dibatalkan dengan pencarian, filter, ringkasan lunas, dan catatan waktu audit di detail |
| 2026-12-19 | Target web development lokal berbingkai handphone ditambahkan untuk iterasi browser; produk tetap Android/iOS dan checkpoint tetap HP fisik |
| 2026-12-19 | Halaman Bayar Kasir pickup diimplementasikan lokal: route `/kasir/payment`, poster QRIS statis resmi merchant terpasang utuh, tunai dengan kembalian, migrasi RPC pickup belum diterapkan ke dev |
| 2026-12-20 | Migrasi Bayar `20261219185521_kasir_pickup_payment` diterapkan ke Supabase dev lewat OpenCode MCP dan terverifikasi read-only; tes pembayaran nyata dan HP fisik belum dilakukan |
| 2026-12-20 | Catatan Waktu Riwayat/detail kasir menampilkan uang diterima dan kembalian untuk pembayaran tunai lunas yang nominalnya tercatat; QRIS dan data lama tanpa nominal tidak menampilkan angka karangan |
| 2026-12-26 | Card Riwayat Kasir direvisi lokal menjadi ledger berkolom dengan rel status dan tombol Detail Pesanan ramping; halaman kasir lain tidak berubah |
| 2026-12-26 | Owner diimplementasikan lokal: drawer Ringkasan/Mode Kasir/Menu/Kategori/Opsi & Topping/Laporan/Pengaturan Outlet, CRUD katalog, Beranda kategori dinamis, laporan baca-saja; foto via URL, tanpa akun staf/jam buka/upload, belum commit/push/tes akun owner live/HP fisik |
| 2026-12-28 | Paket slug katalog aman: input/metadata slug owner dihapus lokal; migrasi trigger server helpers/assign/triggers/constraints/assign_fix diterapkan ke Supabase dev, audit existing bersih, test rollback lulus tanpa data tertinggal; belum commit/push |
| 2026-12-29 | Upload foto menu owner disiapkan lokal: galeri/kamera Android, file web bytes, resize 1600 px kualitas 82, validasi JPEG/PNG/WebP maksimal 2 MB, bucket publik `menu-images` tulis owner saja; migrasi `20261229035324_menu_image_storage` diterapkan ke Supabase dev lewat Dashboard, script verifikasi rollback versi perbaikan dijalankan lewat Dashboard dan sukses tanpa objek tes tertinggal, URL lama tetap sampai diganti |
| 2026-12-29 | Jam operasional outlet: setiap hari 10.00–22.00 WIB, tutup sementara, status server di Beranda/checkout/kasir/owner, checkout ditolak server saat tutup; migrasi `20261228182541_outlet_operating_hours` + `20261228182642_outlet_checkout_gate` diterapkan ke Supabase dev, test rollback lulus tanpa data tertinggal; belum commit/push |
