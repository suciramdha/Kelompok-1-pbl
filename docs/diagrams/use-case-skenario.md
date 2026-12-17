# Skenario Use Case — Seblak Lokuak

> Narasi 8 use case inti. Nama use case, relasi `include`/`extend`, dan penanda
> status ada di [`usecase-lokuak.puml`](usecase-lokuak.puml); perilaku acuan di
> [`../architecture/README.md`](../architecture/README.md).

| Use case | Aktor | Status |
| --- | --- | --- |
| Masuk ke aplikasi | User, Kasir, Owner | Aktif |
| Mengelola keranjang | User | Aktif |
| Checkout pesanan | User | Aktif (pilot pickup-only) |
| Membayar pesanan | User | Aktif |
| Melihat papan pesanan | Kasir | Aktif |
| Mengonfirmasi pembayaran | Kasir | Aktif |
| Mengubah status pesanan | Kasir | Aktif |
| Mengelola katalog | Owner | Belum aktif sebagai layar aplikasi |

---

## Masuk ke aplikasi

| Item | Keterangan |
| --- | --- |
| Aktor | User, Kasir, Owner |
| Prasyarat | Akun terdaftar. User mendaftar sendiri; akun kasir/owner dibuat owner lewat Dashboard Supabase lalu `profiles.role` diubah. |
| Alur utama | 1. Pengguna membuka aplikasi; aplikasi mewajibkan login sebelum layar utama.<br>2. Pengguna mengisi email dan kata sandi.<br>3. Server memvalidasi kredensial dan mengembalikan sesi.<br>4. Aplikasi membaca `profiles` milik pengguna (nama, username, role).<br>5. Aplikasi mengarahkan sesuai role: User ke Beranda, Kasir ke Dashboard Kasir POS (`/kasir`). |
| Alur alternatif | Kredensial salah → pesan error dan tetap di halaman login. Sesi berakhir → kembali ke login. Masuk dengan Google dan Lupa Password belum tersedia (tampil nonaktif); reset sandi dilakukan manual oleh owner. Layar Owner belum ada. |
| Pascakondisi | Sesi aktif; RLS membatasi data sesuai role. |

---

## Mengelola keranjang

| Item | Keterangan |
| --- | --- |
| Aktor | User |
| Prasyarat | Login; katalog termuat. |
| Alur utama | 1. User memilih menu lalu menambahkannya ke keranjang (menu racikan disesuaikan lebih dulu).<br>2. Sistem menyimpan item di `cart_items` dan opsi terpilih di `cart_item_options`; satu keranjang aktif per pengguna.<br>3. User mengubah jumlah, menulis catatan item, atau menghapus item.<br>4. Harga satuan dan total baris dihitung dari master (view `cart_lines` dan `menu_unit_price`), tidak disimpan di keranjang. |
| Alur alternatif | Menekan `−` pada qty 1 memunculkan dialog konfirmasi hapus. Menu yang ditandai habis tidak dapat ditambahkan. Mengubah item membuka Detail/Kustomisasi terisi dan memperbarui item yang sama. |
| Pascakondisi | Isi keranjang tersimpan di DB tanpa nominal harga. |

---

## Checkout pesanan

| Item | Keterangan |
| --- | --- |
| Aktor | User |
| Prasyarat | Login; keranjang berisi minimal satu item; nomor HP/WhatsApp terisi atau diisi saat checkout. |
| Alur utama | 1. User membuka Keranjang & Checkout (`/cart`).<br>2. Memilih metode pengambilan (Pick Up).<br>3. Memilih metode pembayaran QRIS atau tunai.<br>4. Mengisi catatan pesanan bila perlu; nomor HP disimpan ke `profiles.phone` bila berubah.<br>5. Menekan tombol checkout; aplikasi memanggil RPC `create_order` hanya dengan item, opsi, jumlah, metode, alamat, dan catatan (tanpa nominal).<br>6. Server memvalidasi sesi lalu menghitung ulang harga, ongkir, biaya layanan, dan total.<br>7. Server menulis `orders`, `order_addresses`, `order_items`, `order_item_options`, `payments`, dan `order_status_history`, lalu mengosongkan keranjang.<br>8. Aplikasi menampilkan nomor pesanan (`SLK-YYYYMMDD-NNN`). |
| Alur alternatif | Memilih Delivery → opsi nonaktif dengan keterangan "Delivery belum tersedia" dan checkout terkunci. RPC menolak (menu/opsi tidak valid, delivery nonaktif) → pesan error, keranjang tidak berubah. |
| Pascakondisi | Pesanan `status = confirmed`, `payment_status = unpaid`; nominal tersimpan sebagai snapshot. |

---

## Membayar pesanan

| Item | Keterangan |
| --- | --- |
| Aktor | User |
| Prasyarat | Pesanan ada dengan `payment_status = unpaid`; metode QRIS. |
| Alur utama | 1. User membuka Pembayaran QRIS (`/cart/payment`).<br>2. Aplikasi menampilkan QRIS statis outlet dari `outlets.qris_static_payload` (fallback QRIS lokal bila gambar utama gagal dimuat).<br>3. User membayar lewat aplikasi bank/e-wallet di luar aplikasi.<br>4. User menekan tombol klaim pembayaran; aplikasi memanggil RPC `mark_payment_claimed`.<br>5. Server mengubah `payment_status` dari `unpaid` menjadi `waiting_confirmation`. |
| Alur alternatif | Metode tunai → tidak ada langkah QRIS; pelanggan membayar langsung di kasir. RPC menolak bila status bukan `unpaid`. Gambar QRIS gagal dimuat seluruhnya → state error dengan opsi coba lagi. Aplikasi tidak pernah menyatakan pesanan lunas sendiri. |
| Pascakondisi | `payment_status = waiting_confirmation`; menunggu konfirmasi kasir. |

---

## Melihat papan pesanan

| Item | Keterangan |
| --- | --- |
| Aktor | Kasir |
| Prasyarat | Login dengan role kasir. |
| Alur utama | 1. Kasir membuka Dashboard Kasir POS (`/kasir`).<br>2. Aplikasi memuat pesanan lewat `KasirRepository`.<br>3. Aplikasi berlangganan Realtime; pesanan baru atau berubah tampil tanpa refresh manual.<br>4. Kasir membuka pesanan untuk melihat detail atau menindaklanjuti (konfirmasi pembayaran, ubah status). |
| Alur alternatif | Realtime terputus → daftar yang sudah dimuat tetap tampil. Halaman `/kasir/orders` menampilkan semua tanggal termasuk dibatalkan, dengan pencarian dan filter. |
| Pascakondisi | Papan menampilkan status pesanan terbaru. |

---

## Mengonfirmasi pembayaran

| Item | Keterangan |
| --- | --- |
| Aktor | Kasir |
| Prasyarat | Login kasir; pesanan berstatus `unpaid` atau `waiting_confirmation`; uang/QRIS sudah diterima. |
| Alur utama | 1. Kasir memilih pesanan di papan atau detail.<br>2. Kasir menekan aksi konfirmasi pembayaran.<br>3. Aplikasi memanggil RPC `confirm_payment`.<br>4. Server memeriksa role staf dan status pembayaran, mengubah `payment_status` menjadi `paid`, dan mencatat baris `payments` (`confirmed_by = auth.uid()`, nominal dari pesanan). |
| Alur alternatif | Status di luar `unpaid`/`waiting_confirmation` → RPC menolak dan UI menampilkan error. Bukan staf → ditolak RLS/RPC. |
| Pascakondisi | `payment_status = paid`; riwayat pembayaran tercatat. |

---

## Mengubah status pesanan

| Item | Keterangan |
| --- | --- |
| Aktor | Kasir |
| Prasyarat | Login kasir; pesanan ada. |
| Alur utama | 1. Kasir memilih pesanan lalu memilih status berikutnya.<br>2. Aplikasi memanggil RPC `update_order_status`.<br>3. Trigger `validate_order_transition` memeriksa transisi: pickup `confirmed → cooking → ready → completed`, dan `confirmed → cancelled`.<br>4. Trigger `log_order_status` mencatat perubahan ke `order_status_history` beserta pelakunya. |
| Alur alternatif | Transisi ilegal ditolak server. Kasir tidak diberi aksi pembatalan; pembatalan hanya dapat dilakukan pelanggan untuk pesanan `confirmed`. Transisi delivery belum dipakai pada pilot. |
| Pascakondisi | `orders.status` dan riwayat status diperbarui; pelanggan melihat perubahan lewat Realtime. |

---

## Mengelola katalog

| Item | Keterangan |
| --- | --- |
| Aktor | Owner |
| Status | Belum aktif sebagai layar aplikasi; dikerjakan lewat Dashboard Supabase |
| Prasyarat | Owner membuka Dashboard Supabase. |
| Alur utama | 1. Owner memilih tabel katalog: `categories`, `menus`, `option_groups`, `options`, `menu_option_groups`, `menu_options`.<br>2. Owner menambah, mengubah, atau menghapus baris (nama, harga dasar, ketersediaan, urutan, tautan opsi).<br>3. Perubahan menjadi sumber katalog yang dibaca aplikasi. |
| Alur alternatif | Tautan opsi ke menu divalidasi trigger `validate_menu_option` (opsi harus berasal dari grup yang ditautkan ke menu). Batasan kolom (mis. harga dasar ≥ 0, slug unik) menolak nilai tidak valid. Perubahan tampil di aplikasi setelah data dimuat ulang. |
| Pascakondisi | Katalog di DB terbaru; layar owner di aplikasi belum tersedia. |
