# Tasks Backend — Supabase

> Milestone data dan integrasi. Aturan operasional ada di
> [`../../rules/backend.md`](../../rules/backend.md); bentuk tabel dan RLS di
> [`../../architecture/data-model.md`](../../architecture/data-model.md).

**Status:** M0–M5 selesai; M6 `in-progress` (kasir); M7 owner terimplementasi lokal pada 2026-12-26, belum commit/push dan belum dites dengan akun owner live.
**Lingkungan:** `dev` untuk kerja, `prod` hanya dibaca agent.

---

## Ringkasan milestone

| # | Milestone | Status | Ketergantungan |
| --- | --- | --- | --- |
| M0 | Fondasi repo & kontrak | `done` | — |
| M1 | Skema, seed, RLS, RPC | `done` | M0 |
| M2 | Auth & profil | `done` | M1 |
| M3 | Katalog dari DB | `done` | M2 |
| M4 | Cart & alamat | `done` | M3 |
| M5 | Checkout, pesanan, realtime | `done` | M4 |
| M6 | Layar kasir | `in-progress` | M5 + desain |
| M7 | Layar owner | `in-progress` | Implementasi lokal selesai; verifikasi akun owner live dan HP fisik |

File milestone baru dibuat saat milestone itu mulai dikerjakan, bukan sebagai
file kosong.

---

## M0 — Fondasi repo & kontrak

**Dokumen:** `AGENTS.md`, `docs/rules/backend.md`, `docs/architecture/*`,
`docs/tasks/*`, `README.md`.

**Kode:**

- `supabase/config.toml`, folder `migrations/`, dan `seed.sql` (placeholder
  dev-only).
- Dependency `supabase_flutter` di `pubspec.yaml`.
- `lib/core/supabase/supabase_client.dart` meresolusi konfigurasi dari
  `--dart-define` untuk release/CI dan dari `assets/config/supabase_dev.json`
  (gitignored, debug only) untuk `flutter run` tanpa flag; bila kosong melempar
  `SupabaseConfigurationException` berisi pesan konfigurasi, bukan crash tanpa
  penjelasan.
- `.env.example` (nama variabel saja), `.gitignore` untuk `.env*`,
  `assets/config/supabase_dev.json`, dan `supabase/.temp/`; yang di-commit hanya
  `assets/config/supabase_dev.example.json` tanpa nilai.

**Acceptance:** `flutter analyze` dan `flutter test` bersih; client memberi pesan
konfigurasi jelas bila kunci kosong; tidak ada kunci di repo.

---

## M1 — Skema, seed, RLS, RPC

**Isi:**

- Migrasi extension (`citext`, `pgcrypto`), enum, tabel, index.
- Migrasi RLS + helper `is_staff()`, `is_owner()`.
- Migrasi trigger: `handle_new_user`, `guard_role_change`,
  `validate_order_transition`, `log_order_status`, `validate_menu_option`,
  `set_updated_at`.
- Migrasi RPC: `create_order`, `cancel_order`, `update_order_status`,
  `next_order_number`.
- `seed.sql`: katalog dari mock + satu baris `outlets` (pickup-only).
- `supabase/README.md`: alur migrasi + 5 query verifikasi.

**Acceptance:** `db push` ke `dev` bersih; seed berhasil; query verifikasi di
`data-model.md` §Verifikasi memberi hasil yang diharapkan; perintah `prod`
ditulis di laporan tanpa dijalankan.

---

## M2 — Auth & profil

**Isi:**

- Login sheet + daftar akun (email + password); konfirmasi email **mati**
  selama pilot.
- Sesi disimpan, redirect per role: `user` → shell pelanggan, `kasir` →
  `/kasir` (M6), `owner` → `/owner` dan boleh masuk Mode Kasir.
- Deferred intent: aksi tambah/pesan dilanjutkan setelah login.
- `ProfileRepository`: baca/ubah `profiles`, email dari sesi.
- Tidak ada alur lupa password (ditunda); tidak ada self-register staf.

**Acceptance:** login/daftar/logout berfungsi; role salah tidak bisa membuka
shell pelanggan; profil tersimpan ke DB dan bertahan setelah restart.

---

## M3 — Katalog dari DB

**Isi:**

- Repository katalog: kategori, menu, grup opsi, opsi.
- Beranda, Detail Menu, Kustomisasi membaca DB; `anon` boleh baca.
- Loading/empty/error memakai komponen yang ada; tanpa delay palsu.
- `image_url` remote; `spice_label` diturunkan dari opsi.
- Menu tidak tersedia menampilkan state disabled.

**Acceptance:** katalog tampil tanpa login; perubahan `is_available` di dev
tercermin di app; tidak ada akses Supabase langsung dari widget.

**Follow-up:** verifikasi visual di HP fisik (katalog tanpa login + perubahan
`is_available`) belum dijalankan karena tidak ada perangkat terhubung.

---

## M4 — Cart & alamat

**Isi:**

- `CartRepository`: satu cart per user, item + opsi, hitung harga dari master.
- Tambah ke cart mewajibkan login (deferred intent dari M2).
- `AddressRepository`: daftar, tambah, ubah, hapus, alamat utama.
- Alamat utama unik per user dijaga DB; UI mengikuti.
- Harga cart tidak disimpan; dihitung ulang saat dibaca.

**Acceptance:** cart bertahan setelah restart dan lintas device; alamat
tersimpan di DB; menghapus alamat utama mempromosikan alamat lain; user lain
tidak bisa membaca cart/alamat.

---

## M5 — Checkout, pesanan, realtime

**Isi:**

- `OrderRepository` memanggil `create_order`; client tidak mengirim nominal.
- Pesanan + Detail Pesanan membaca DB; snapshot ditampilkan apa adanya.
- Realtime pada `orders` untuk status; fallback tarik manual.
- Pickup-only: opsi Delivery disabled + pesan; server menolak delivery.
- Pembayaran: QRIS statis dari outlet; status `unpaid` →
  `waiting_confirmation` setelah pelanggan menekan "Saya Sudah Bayar"; **bukan**
  sukses palsu.
- Pembatalan lewat `cancel_order`, hanya saat `confirmed`.

**Acceptance:** satu pesanan nyata masuk DB dan terlihat di dashboard; total
cocok dengan perhitungan server; status berubah realtime di app; delivery
ditolak; pesanan batal tidak bisa diubah lagi.

---

## M6 — Layar kasir

**Status:** `in-progress`. Dashboard Kasir POS (`/kasir`) dari screen Stitch
(`0fa193bf69ca4a7190514f0bcadcd088`): papan pesanan realtime lewat
`KasirRepository`; konfirmasi pembayaran dan ubah status memakai RPC existing
(`confirm_payment`, `update_order_status`).

Daftar Pesanan (`/kasir/orders`), Detail Pesanan Kasir (`/kasir/:id`), dan
Riwayat (`/kasir/history`, pesanan selesai/dibatalkan dengan catatan waktu
status dan pembayaran terkonfirmasi) sudah ada.

Halaman Bayar (`/kasir/payment`) sudah dibuat khusus pickup belum
lunas: poster QRIS statis resmi merchant ditampilkan utuh tanpa crop di
aplikasi kasir atau tunai
dengan uang diterima dan kembalian. Migrasi
`20261219185521_kasir_pickup_payment.sql` menyiapkan RPC
`confirm_pickup_payment`, kolom tunai/kembalian, dan aturan pickup wajib
lunas sebelum `completed`; migrasi ini **sudah diterapkan** ke Supabase dev
lewat OpenCode MCP dan terverifikasi read-only, jadi konfirmasi Bayar bisa
memakai RPC tersebut di environment dev. Tes pembayaran nyata belum dilakukan.

**Pekerjaan M6 berikutnya (belum dikerjakan):** Manajemen Status Pesanan.

**Acceptance:** kasir tidak perlu dashboard eksternal untuk satu shift;
transisi status ilegal tetap ditolak server.

---

## M7 — Layar owner

**Status:** `in-progress` — implementasi lokal selesai pada 2026-12-26 atas
persetujuan pengguna, tanpa migrasi baru. Belum commit/push, belum dites
dengan akun owner live, dan belum dites di HP fisik.

**Isi lokal:**

- Shell drawer tanpa bottom bar: Ringkasan, Mode Kasir, Menu, Kategori,
  Opsi & Topping, Laporan Penjualan, Pengaturan Outlet, Keluar.
- CRUD kategori/menu/grup opsi/opsi lewat RLS owner existing, tandai
  habis/tersedia dan unggulan. Slug katalog adalah identitas internal:
  input/metadata slug owner dihapus lokal dan migrasi slug server
  (`20261228154117` helpers, `20261228154205` assign, `20261228154314`
  triggers, `20261228154400` constraints, `20261228154931` assign fix)
  sudah diterapkan ke Supabase dev pada 28 Desember 2026 agar server
  membuat slug sekali saat insert, memberi suffix unik, dan menguncinya
  immutable. Audit existing bersih dan script rollback
  `supabase/tests/catalog_slug_server_test.sql` lulus tanpa data tertinggal.
  Column privilege slug adalah lanjutan sesudah aplikasi baru terpasang. Grup semantik baru seperti kuah/topping
  belum otomatis dikenali hanya dari nama karena jenis grup masih ditebak
  dari slug existing.
- Simpan menu menyelaraskan tautan grup/opsi dengan upsert tautan baru
  sebelum menghapus tautan usang dan mempertahankan override existing;
  kegagalan sebagian dilaporkan jujur agar bisa dicoba lagi dari form.
- Beranda pelanggan membaca kategori aktif dinamis urut `sort_order`,
  menyembunyikan kategori kosong, dan menu seblak non-unggulan tetap tampil.
- Ringkasan dan laporan memakai definisi terpisah: omzet hanya pesanan
  lunas, sedangkan pesanan dibuat/selesai/dibatalkan dihitung sendiri.
  Detail transaksi laporan baca-saja tanpa aksi pembayaran/status/WhatsApp.
- Pengaturan outlet mengubah identitas, koordinat, delivery, ongkir,
  biaya layanan, minimum gratis ongkir, dan radius dengan konfirmasi.
- Jam operasional outlet: setiap hari 10.00–22.00 WIB, tutup lewat tengah
  malam, buka 24 jam bila jam sama, dan Tutup sementara. Migrasi
  `20261228182541_outlet_operating_hours.sql` dan
  `20261228182642_outlet_checkout_gate.sql` sudah diterapkan ke Supabase dev;
  script rollback `supabase/tests/outlet_operating_hours_test.sql` lulus
  tanpa data tertinggal. `preview_checkout` dan `create_order` menolak
  pesanan baru saat tutup; pesanan lama tetap diproses kasir.
- Foto menu memakai upload galeri/kamera Android atau file web, preview
  draft, ganti/hapus, dan bucket publik `menu-images` owner-only untuk
  tulis. Migrasi `20261229035324_menu_image_storage` diterapkan ke
  Supabase dev lewat Dashboard 29 Desember 2026; script verifikasi rollback
  versi perbaikan dijalankan lewat Dashboard pada tanggal yang sama dan
  sukses (`Success. No rows returned`) sesudah kegagalan delete langsung
  `storage.objects` oleh `protect_delete` pada versi awal, tanpa objek tes
  tertinggal. URL eksternal lama tetap tampil sampai diganti. Akun staf,
  stok, promo, refund, dan export belum termasuk.

**Acceptance lokal:** owner dapat mengelola katalog dan outlet dari aplikasi
tanpa deploy; acceptance live baru terbukti setelah login akun owner dan
mutasi katalog/outlet nyata diuji dengan persetujuan pengguna.

---

## Aturan milestone

- Satu milestone per iterasi; jangan mencampur migrasi dan UI besar.
- Setiap perubahan skema = satu file migrasi baru.
- Migrasi dijalankan ke `dev` sebelum UI memakainya.
- Perintah `prod` ditulis di laporan, tidak dijalankan agent.
- Status di tabel diperbarui pada perubahan yang sama.
