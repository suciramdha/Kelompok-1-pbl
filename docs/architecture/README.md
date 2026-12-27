# Arsitektur — Seblak Lokuak

> Gambaran sistem: role, alur data, environment, dan batasan. Bentuk tabel,
> policy, dan RPC ada di [`data-model.md`](data-model.md). Aturan operasional
> ada di [`../rules/backend.md`](../rules/backend.md).

**Status:** aplikasi nyata, pilot teknis. **Klien produk:** Flutter
(Android/iOS); web hanya target development lokal berbingkai handphone.
**Backend:** Supabase. **Outlet:** satu.

---

## 1. Peran

| Role | Akses data | Antarmuka |
| --- | --- | --- |
| `anon` | Baca katalog: kategori, menu, grup opsi, opsi, outlet | Beranda, Detail Menu, Kustomisasi |
| `user` | Baris miliknya: profil, alamat, cart, order, payment, favorit | Shell pelanggan |
| `kasir` | Semua order + payment; ubah status | Dashboard Kasir POS (`/kasir`): papan pesanan realtime |
| `owner` | Semua, termasuk katalog dan ringkasan | Dashboard owner (`/owner`) + Mode Kasir (`/kasir`) |

`kasir` dan `owner` **tidak** mendaftar sendiri. Akun dibuat manual oleh owner
lewat dashboard Supabase, lalu `profiles.role` diubah.

**Rasional:** satu tabel `profiles` dengan enum role + helper `security definer`
dipilih daripada JWT custom claim, karena perubahan role langsung berlaku tanpa
menunggu refresh token, dan tidak ada dua sumber identitas.

---

## 2. Alur utama

### Pelanggan

1. Buka aplikasi tanpa login → katalog dibaca `anon`.
2. Tekan tambah/pesan → login sheet muncul; setelah berhasil, aksi yang tertunda
   dilanjutkan (deferred intent).
3. Item masuk `carts` (satu cart aktif per user, harga tidak disimpan).
4. Checkout memanggil RPC `create_order`: server menghitung ulang harga, ongkir,
   dan total, lalu menulis order + item + opsi + payment + history. Nomor
   handphone/WhatsApp wajib diisi di checkout dan disimpan ke `profiles.phone`
   sebelum RPC dipanggil bila berubah.
5. Cart dikosongkan; pelanggan melihat status lewat Realtime.

### Kasir (pilot)

1. Pesanan masuk dengan status `confirmed` dan `payment_status = unpaid`.
2. Kasir membuka Dashboard Kasir POS (`/kasir`); pesanan baru tampil lewat
   Realtime tanpa refresh manual. Kasir menandai
   `waiting_confirmation` → `paid` lewat RPC `confirm_payment`.
3. Kasir mengubah status `confirmed → cooking → delivering/completed` sesuai
   metode lewat RPC `update_order_status`. Trigger menolak transisi ilegal dan
   mencatat pelakunya.
4. Dashboard Supabase tetap dipakai untuk pekerjaan kasir di luar papan
   dashboard ini.

### Owner

1. Login owner masuk `/owner` dengan drawer Ringkasan, Mode Kasir, Menu,
   Kategori, Opsi & Topping, Laporan Penjualan, dan Pengaturan Outlet.
2. Katalog dikelola lewat repository owner dan RLS existing tanpa migrasi
   baru; Beranda membaca kategori aktif dinamis.
3. Omzet ringkasan/laporan hanya dari pesanan lunas pada periode terpilih,
   terpisah dari jumlah pesanan dibuat/selesai/dibatalkan.
4. Detail transaksi laporan baca-saja; aksi pembayaran/status tetap di
   Mode Kasir. Foto menu memakai URL, sedangkan upload, akun staf, dan jam
   buka/tutup belum termasuk.

---

## 3. Komponen

```mermaid
flowchart LR
  App[Flutter app] -->|anon read| Catalog[(katalog)]
  App -->|auth + RLS| Cart[(cart & alamat)]
  App -->|RPC| Order[create_order]
  Order --> DB[(orders, payments, history)]
  DB -->|Realtime| App
  Dashboard[Supabase dashboard] -->|service role| DB
  DB -->|trigger| Guard[transisi status + history]
```

- **Katalog** dibaca langsung lewat PostgREST dengan RLS `anon`.
- **Cart dan alamat** dibaca/ditulis lewat repository dengan RLS per baris.
- **Checkout** hanya lewat RPC; tidak ada policy insert langsung ke `orders`.
- **Dashboard Kasir POS** membaca dan mengubah pesanan lewat `KasirRepository`
  dengan RLS; konfirmasi pembayaran dan ubah status hanya lewat RPC existing.
- **Dashboard Supabase** (manual) memakai service role sehingga melewati RLS,
  tetapi **tidak** melewati trigger validasi transisi dan pencatatan history.
  Dipakai untuk pekerjaan kasir/owner di luar papan kasir dan layar owner.

Use case dan skenario aktor: [`usecase-lokuak.puml`](../diagrams/usecase-lokuak.puml)
dan [`use-case-skenario.md`](../diagrams/use-case-skenario.md).

---

## 4. Environment

| Environment | Fungsi | Akses agent |
| --- | --- | --- |
| `dev` | Migrasi, seed, verifikasi query | Baca + tulis |
| `prod` | Data pelanggan | Baca saja |

- Tanpa Docker: tidak ada Postgres lokal. Semua uji query memakai `dev`.
- Migrasi hanya lewat file di `supabase/migrations/`.
- Agent tidak menjalankan operasi tulis ke `prod`; perintah diserahkan ke
  pengguna.
- Aplikasi dev membaca konfigurasi dari `assets/config/supabase_dev.json`
  (gitignored, debug only); release/CI memakai `--dart-define`.

**Rasional:** Docker tidak diizinkan pengguna. Konsekuensinya tidak ada
lingkungan sekali pakai untuk uji RLS, sehingga verifikasi bersifat manual
(lihat §7).

---

## 5. Pembayaran

- Metode: `qris` dan `cash`.
- Pilot: pelanggan memilih metode, lalu **kasir** menandai lunas setelah uang
  diterima. Aplikasi tidak pernah menyatakan "lunas" sendiri.
- Status pembayaran terpisah dari status pesanan:
  `unpaid → waiting_confirmation → paid` (atau `refunded`).
- QRIS statis outlet disimpan di `outlets.qris_static_payload`; generator
  eksternal tidak lagi dipanggil dari client.
- Payment gateway (Midtrans/Xendit) belum dipakai; butuh verifikasi merchant dan
  webhook.

**Rasional:** tanpa webhook, client tidak bisa memverifikasi uang masuk. Animasi
"sukses" tanpa bukti bayar adalah bug, bukan fitur.

---

## 6. Fulfillment

- Pilot **pickup-only**. Opsi Delivery tetap tampil tetapi disabled dengan
  keterangan "Delivery belum tersedia"; checkout terkunci.
- Server tetap menolak `fulfillment = delivery` selama `outlets.delivery_enabled`
  bernilai false.
- Ongkir dan radius sudah disiapkan di `outlets` agar bisa diaktifkan tanpa
  migrasi baru.
- Tidak ada role kurir; pengantaran dilakukan staf warung saat delivery aktif.

---

## 7. Batasan yang diterima

| Batasan | Konsekuensi |
| --- | --- |
| Free tier | Project bisa di-pause saat aktivitas rendah; upgrade Pro pada pesanan nyata pertama |
| Tanpa Docker | Tidak ada DB lokal; verifikasi RLS manual di `dev` |
| Tanpa test RLS otomatis | Kebocoran hanya terdeteksi lewat query verifikasi manual |
| Tanpa lupa password | Akun yang lupa sandi direset manual oleh owner |
| Dashboard Supabase manual | Pekerjaan kasir/owner di luar Dashboard Kasir POS dan layar owner tetap manual lewat dashboard Supabase |
| Tanpa Storage | Foto menu memakai remote URL; upload ditunda |
| Favorit ditunda | Tabel ada, angka tampil 0 |

Verifikasi RLS manual: `data-model.md` §Verifikasi.

---

## 8. Di luar cakupan

- Multi-outlet dan multi-tenant.
- Kurir sebagai role terpisah.
- Payment gateway dan refund otomatis.
- Offline-first / sinkronisasi.
- Push notification.
- Web publik/desktop/tablet sebagai produk. Target web lokal hanya untuk
  development dan tidak mengubah cakupan produk.
- Promo, voucher, poin, langganan.
