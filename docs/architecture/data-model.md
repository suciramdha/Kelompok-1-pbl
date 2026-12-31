# Data Model — Seblak Lokuak

> Bentuk tabel, kolom, policy RLS, dan RPC. Aturan operasional ada di
> [`../rules/backend.md`](../rules/backend.md); alur sistem di
> [`README.md`](README.md).

**Prinsip:** master ternormalisasi, transaksi menyimpan snapshot, uang dalam
integer rupiah, semua tabel ber-RLS.

---

## 1. Konvensi

- PK `uuid` default `gen_random_uuid()`.
- Uang `integer` rupiah; waktu `timestamptz`.
- Enum Postgres untuk nilai tertutup.
- Snapshot memakai akhiran `_snapshot`.
- `citext` untuk `slug` dan `username`.
- Semua tabel: `created_at timestamptz not null default now()`; tabel yang bisa
  berubah: `updated_at` lewat trigger `set_updated_at()`.

---

## 2. ERD

```mermaid
erDiagram
  profiles ||--o{ addresses : memiliki
  profiles ||--o| carts : memiliki
  profiles ||--o{ orders : membuat
  profiles ||--o{ favorites : menyimpan

  categories ||--o{ menus : mengelompokkan
  menus ||--o{ menu_option_groups : punya
  option_groups ||--o{ menu_option_groups : dipakai
  option_groups ||--o{ options : berisi
  menus ||--o{ menu_options : menawarkan
  options ||--o{ menu_options : tersedia_di

  carts ||--o{ cart_items : berisi
  menus ||--o{ cart_items : dipilih
  cart_items ||--o{ cart_item_options : memilih
  options ||--o{ cart_item_options : opsi

  outlets ||--o{ orders : melayani
  orders ||--o| order_addresses : dikirim_ke
  orders ||--o{ order_items : berisi
  order_items ||--o{ order_item_options : memilih
  orders ||--o{ payments : dibayar
  orders ||--o{ order_status_history : mencatat
```

---

## 3. Enum

| Enum | Nilai |
| --- | --- |
| `user_role` | `user`, `kasir`, `owner` |
| `option_group_type` | `single`, `multi` |
| `fulfillment` | `delivery`, `pickup` |
| `order_status` | `confirmed`, `cooking`, `ready`, `delivering`, `completed`, `cancelled` |
| `payment_status` | `unpaid`, `waiting_confirmation`, `paid`, `refunded` |
| `payment_method` | `qris`, `cash` |

---

## 4. Identitas

### `profiles`

| Kolom | Tipe | Catatan |
| --- | --- | --- |
| `id` | uuid PK | = `auth.users.id`, `on delete cascade` |
| `role` | `user_role` | default `user`; diubah owner |
| `full_name` | text | |
| `username` | citext | unik |
| `phone` | text | |
| `avatar_url` | text | remote URL |
| `created_at`, `updated_at` | timestamptz | |

Email **tidak** disimpan di sini; dibaca dari sesi `auth.users`.

### `favorites`

| Kolom | Tipe | Catatan |
| --- | --- | --- |
| `user_id` | uuid FK | |
| `menu_id` | uuid FK | |
| `created_at` | timestamptz | |

PK gabungan `(user_id, menu_id)`. Tabel disiapkan; UI favorit belum ada dan
angka tampil 0.

---

## 5. Katalog

### `categories`

`id`, `slug` (citext unik), `name`, `sort_order`, `is_active`.

### `menus`

| Kolom | Tipe | Catatan |
| --- | --- | --- |
| `id` | uuid PK | |
| `slug` | citext | unik |
| `name`, `description` | text | |
| `category_id` | uuid FK | |
| `base_price` | integer | ≥ 0 |
| `compare_at_price` | integer null | harga coret |
| `image_url` | text null | public URL bucket `menu-images` atau URL eksternal lama |
| `badge` | text null | mis. `Best Seller #1` |
| `cook_time_minutes` | integer null | |
| `is_available` | boolean | default true |
| `is_featured` | boolean | default false |
| `sort_order` | integer | |

`spice_label` tidak disimpan; diturunkan dari opsi pedas yang ditawarkan menu.

Foto menu baru diupload owner ke bucket publik `menu-images` dengan path
acak `menus/<uuid-v4>.<jpg|png|webp>`, maksimum 2 MB, MIME JPEG/PNG/WebP.
Bucket publik hanya untuk membaca katalog; insert/update/delete/listing
Storage hanya authenticated owner lewat `public.is_owner()`. Migrasi
`20261229035324_menu_image_storage` diterapkan ke Supabase dev lewat
Dashboard pada 29 Desember 2026. Script verifikasi rollback versi awal
gagal pada delete langsung `storage.objects` karena `protect_delete`
Supabase; versi perbaikan dijalankan lewat Dashboard pada tanggal yang sama
dan sukses (`Success. No rows returned`), tanpa objek tes tertinggal.
Flutter upload foto masih lokal belum commit. URL eksternal lama tetap bekerja sampai
diganti; menghapus foto mengosongkan `image_url` dan pelanggan melihat
fallback foto stok existing.

### `option_groups`

`id`, `slug` (unik), `name`, `type` (`single`/`multi`), `is_required`,
`min_select`, `max_select`, `sort_order`.

### `options`

`id`, `group_id` FK, `slug`, `name`, `description`, `price_delta` (integer),
`icon_key` (text null), `is_recommended`, `max_qty`, `sort_order`,
`is_active`, `tag` (text null). Unik `(group_id, slug)`.

Slug kategori/menu/grup unik global dan slug opsi unik per grup adalah
identitas internal, bukan input owner. Migrasi
`20261228154117_catalog_slug_helpers`,
`20261228154205_catalog_slug_assign`,
`20261228154314_catalog_slug_triggers`,
`20261228154400_catalog_slug_constraints`, dan koreksi
`20261228154931_catalog_slug_assign_fix` sudah diterapkan ke Supabase dev
pada 28 Desember 2026. Trigger insert membuat slug dari nama dengan suffix
unik serta guard update membuat slug immutable saat rename. Slug existing tidak
diregenerate karena dipakai route menu, presentasi kategori, dan logika
racikan (`kuah`, `level-pedas`, `suhu`, `topping-*`, `level-N`). Seed/service
database boleh mempertahankan slug eksplisit; authenticated owner tidak bisa.
Constraint format slug/nama masih `NOT VALID`; audit existing 28 Desember
2026 bersih (4 kategori, 19 menu, 7 grup, 30 opsi), validasi constraint
adalah operasi lanjutan terpisah.

`icon_key` dipetakan ke `IconData` di Flutter; **jangan** menyimpan ikon di DB.
`tag` menyimpan label pendek desain (`Gurih`, `Favorit`, `Ekstrem`) yang berlaku
untuk semua menu.

### `menu_option_groups`

PK `(menu_id, group_id)`; `sort_order`, `is_required_override`,
`min_select_override`, `max_select_override`.

### `menu_options`

PK `(menu_id, option_id)`; `sort_order`, `price_delta_override`,
`name_override`, `description_override`.
Subset per menu agar level pedas satu menu tidak muncul di menu lain. Trigger
memvalidasi bahwa `option_id` berasal dari grup yang ditautkan ke menu itu.
Override nama/deskripsi dipakai layar Detail Menu; halaman Kustomisasi memakai
nama/deskripsi dasar opsi.

### `outlets`

Satu baris.

`id`, `name`, `address_line`, `phone`, `latitude`, `longitude`,
`delivery_enabled` (boolean, pilot = false), `delivery_fee_flat`, `service_fee`,
`free_delivery_min`, `max_delivery_km`, `qris_static_payload`, `is_active`,
`opening_time`, `closing_time`, `temporarily_closed`, `timezone`.

Jam operasional sudah diterapkan ke Supabase dev dalam dua migrasi:
`20261228182541_outlet_operating_hours.sql` (kolom, default setiap hari
10.00–22.00 `Asia/Jakarta`, RPC status) dan
`20261228182642_outlet_checkout_gate.sql` (gerbang `outlet_closed` di
`checkout_quote_internal`); script rollback
`supabase/tests/outlet_operating_hours_test.sql` lulus tanpa data tertinggal.
`is_active` tetap penanda outlet aktif di sistem, bukan buka/tutup. Jam tutup
lebih kecil dari jam buka berarti lewat tengah malam; jam yang sama berarti
buka 24 jam; `temporarily_closed` selalu menang.

---

## 6. Alamat & keranjang

### `addresses`

`id`, `user_id` FK, `label`, `recipient_name`, `phone`, `address_line`, `detail`,
`note`, `latitude` (numeric 9,6), `longitude`, `is_primary`, timestamps.

Index unik parsial: satu alamat utama per user —
`unique (user_id) where is_primary`.

Invariant dijalankan trigger: alamat pertama otomatis utama, primary baru
menurunkan primary lama, dan menghapus primary mempromosikan alamat tertua.
Repository tidak membersihkan primary lain sendiri.

### `carts`

`id`, `user_id` FK **unik**, `fulfillment` null, `payment_method` null,
`address_id` FK null, `note`, `updated_at`. Satu cart aktif per user.

### `cart_items`

`id`, `cart_id` FK, `menu_id` FK, `quantity` (> 0), `note`. Tanpa harga; harga
dihitung dari master saat dibaca dan divalidasi ulang saat checkout.

### `cart_item_options`

PK `(cart_item_id, option_id)`; `quantity` default 1.

### `cart_lines` (view)

`cart_id`, `cart_item_id`, `menu_id`, `slug`, `name`, `image_url`, `quantity`,
`note`, `is_available`, `created_at`, `options` (jsonb: `option_id`,
`option_slug`, `group_slug`, `group_label`, `option_label`, `delta`, `qty`),
`unit_price`, `line_total`. `security_invoker = true`; harga memakai
`menu_unit_price()` sehingga selalu sama dengan perhitungan checkout.

---

## 7. Transaksi

### `orders`

| Kolom | Tipe | Catatan |
| --- | --- | --- |
| `id` | uuid PK | |
| `order_number` | text unik | `SLK-YYYYMMDD-NNN` |
| `user_id` | uuid FK | |
| `outlet_id` | uuid FK | |
| `status` | `order_status` | default `confirmed` |
| `payment_status` | `payment_status` | default `unpaid` |
| `payment_method` | `payment_method` | |
| `fulfillment` | `fulfillment` | pilot hanya `pickup` |
| `note` | text null | catatan driver/pesanan |
| `subtotal`, `delivery_fee`, `service_fee`, `total` | integer | dihitung server |
| `created_at`, `updated_at` | timestamptz | |

### `order_addresses`

1:1 dengan `orders` (`order_id` PK): `recipient_name`, `phone`, `address_line`,
`detail`, `note`, `latitude`, `longitude`. Snapshot saat checkout.

### `order_items`

`id`, `order_id` FK, `menu_id` FK null (`on delete set null`),
`name_snapshot`, `unit_price_snapshot`, `quantity`, `note`, `is_customize`,
`line_total`.

### `order_item_options`

`id`, `order_item_id` FK, `group_label_snapshot`, `option_label_snapshot`,
`price_delta_snapshot`, `quantity`. Satu baris per opsi terpilih.

### `payments`

`id`, `order_id` FK, `method`, `status`, `amount`, `confirmed_by` FK null,
`confirmed_at` null, `created_at`. Satu baris per percobaan/konfirmasi.
Migrasi Bayar `20261219185521_kasir_pickup_payment` yang sudah diterapkan
ke Supabase dev menambah `cash_tendered` dan
`cash_change` null untuk QRIS/data lama, serta indeks unik satu baris `paid`
per pesanan.

### `order_status_history`

`id`, `order_id` FK, `from_status` null, `to_status`, `changed_by` uuid null,
`created_at`. `changed_by` null berarti perubahan dari dashboard/service role.

### `order_number_counters` (internal)

`order_date` date PK, `last_number` integer, `updated_at`. Counter harian untuk
`next_order_number()`; RLS aktif tanpa policy dan tidak diakses client.

---

## 8. RLS matrix

S = select, I = insert, U = update, D = delete. `—` = tidak diizinkan.

| Tabel | anon | user | kasir | owner |
| --- | --- | --- | --- | --- |
| `profiles` | — | S/U milik sendiri (role tidak bisa diubah) | S semua | S/I/U/D |
| `favorites` | — | S/I/D milik sendiri | S milik sendiri | S/I/D milik sendiri |
| `categories` | S | S | S | S/I/U/D |
| `menus` | S | S | S | S/I/U/D |
| `option_groups`, `options` | S | S | S | S/I/U/D |
| `menu_option_groups`, `menu_options` | S | S | S | S/I/U/D |
| `outlets` | S | S | S | S/U |
| `addresses` | — | S/I/U/D milik sendiri | — | — |
| `carts`, `cart_items`, `cart_item_options` | — | S/I/U/D milik sendiri | — | — |
| `orders` | — | S milik sendiri | S semua + U status | S semua + U |
| `order_addresses`, `order_items`, `order_item_options` | — | S lewat order miliknya | S semua | S semua |
| `payments` | — | S miliknya | S semua + I/U | S semua + I/U |
| `order_status_history` | — | S lewat order miliknya | S semua | S semua |

Insert `orders` **tidak punya policy**; hanya lewat RPC `create_order`.
Penulisan `order_items`, `order_item_options`, `order_addresses`, dan history
hanya dari RPC/trigger. `anon` dicabut privilege tabelnya pada tabel transaksi
sehingga akses langsung gagal `permission denied`, bukan sekadar 0 baris.
Kasir boleh update baris `orders`, tetapi trigger `guard_order_money` mengunci
kolom nominal dan identitas untuk non-owner.

---

## 9. RPC

| Fungsi | Argumen | Perilaku |
| --- | --- | --- |
| `create_order` | `p_items jsonb`, `p_fulfillment`, `p_payment_method`, `p_address_id`, `p_note` | Validasi sesi, hitung harga + ongkir, tolak delivery saat nonaktif dan pesanan baru saat outlet tutup (`outlet_closed` dari `checkout_quote_internal`, migrasi jam outlet sudah diterapkan ke dev), tulis order + item + opsi + payment + history, kosongkan cart, kembalikan `order_number` |
| `outlet_status` | `p_at timestamptz default now()` | Status buka/tutup outlet aktif dari waktu server `Asia/Jakarta`, jadwal, tutup sementara, dan perubahan berikutnya; sudah diterapkan ke Supabase dev (`20261228182541_outlet_operating_hours.sql`) |
| `cancel_order` | `p_order_id uuid` | Hanya pemilik dan hanya saat `confirmed` |
| `mark_payment_claimed` | `p_order_id uuid` | Hanya pemilik; hanya dari `unpaid` ke `waiting_confirmation`; raise bila bukan `unpaid` |
| `confirm_payment` | `p_order_id uuid` | Hanya staf; jalur delivery dari `unpaid`/`waiting_confirmation` ke `paid`; insert baris `payments` (`method`/`amount` dari order, `confirmed_by = auth.uid()`) dalam satu transaksi. Pickup ditolak di jalur ini sejak migrasi Bayar diterapkan ke dev |
| `confirm_pickup_payment` | `p_order_id uuid`, `p_method payment_method`, `p_cash_tendered integer` | Sudah diterapkan ke Supabase dev; hanya staf dan pickup belum lunas tidak batal, metode akhir QRIS statis/tunai, total dari order, tunai wajib cukup dan kembalian dihitung server, satu baris `paid` per pesanan |
| `update_order_status` | `p_order_id uuid`, `p_status order_status` | Hanya staf; trigger tetap memvalidasi transisi |
| `next_order_number` | — | Internal; counter harian |
| `menu_unit_price` | `p_menu_id uuid`, `p_options jsonb` | `base_price` + Σ(delta opsi × qty); memakai override `menu_options`; raise bila menu/opsi tidak valid |
| `reserve_stock_for_order` | `p_items jsonb` | Internal, revoke-only dari `public`/`anon`/`authenticated`; dipanggil `create_order`; reservasi atomik stok menu dan topping bersama, gagal total bila kurang |
| `owner_adjust_menu_stock` | `p_menu_id uuid`, `p_delta integer` | Hanya owner (`is_owner()`); sesuaikan `menus.stock_quantity` untuk menu `track_stock`, kembalikan kuantitas baru |
| `owner_adjust_topping_stock` | `p_stock_item_id uuid`, `p_delta integer` | Hanya owner (`is_owner()`); sesuaikan `stock_items.quantity` untuk item `track_stock`, kembalikan kuantitas baru |
| `owner_set_menu_stock` | `p_menu_id uuid`, `p_track_stock boolean`, `p_quantity integer`, `p_low_threshold integer`, `p_expected_quantity integer default null` | Hanya owner (`is_owner()`); atur ulang stok menu; raise `stock_changed` bila kuantitas harapan basi |
| `owner_set_topping_stock` | `p_stock_item_id uuid`, `p_name text`, `p_track_stock boolean`, `p_quantity integer`, `p_low_threshold integer`, `p_expected_quantity integer default null` | Hanya owner (`is_owner()`); atur ulang nama dan stok topping; raise `stock_changed` bila kuantitas harapan basi |

`p_items` berbentuk
`[{"menu_id","quantity","note","options":[{"option_id","quantity"}]}]`. Harga
satuan dan delta opsi dihitung ulang server dari master; client tidak mengirim
nominal.

Aturan: `security definer`, `set search_path = public`, periksa `auth.uid()`
sendiri.

---

## 10. Trigger

| Trigger | Tabel | Fungsi |
| --- | --- | --- |
| `handle_new_user` | `auth.users` | Buat `profiles` dengan role `user` |
| `guard_role_change` | `profiles` | Tolak perubahan `role` selain oleh owner |
| `validate_order_transition` | `orders` | Tolak transisi ilegal untuk semua aktor |
| `guard_order_money` | `orders` | Tolak perubahan nominal/identitas oleh non-owner |
| `log_order_status` | `orders` | Tulis `order_status_history` |
| `validate_menu_option` | `menu_options` | Pastikan opsi berasal dari grup yang ditautkan ke menu |
| `*_assign_slug` | `categories`, `menus`, `option_groups`, `options` | Buat slug server-side unik saat insert |
| `*_guard_slug` | `categories`, `menus`, `option_groups`, `options` | Slug immutable saat update/rename |
| `addresses_enforce_single_primary` | `addresses` | Before insert/update: alamat pertama jadi utama, primary baru menurunkan primary lain |
| `addresses_promote_primary` | `addresses` | After delete: promosikan alamat tertua bila tidak ada primary |
| `set_updated_at` | tabel ber-`updated_at` | Perbarui timestamp |
| `stock_items_touch_updated_at` | `stock_items` | Before update: set `updated_at` (`touch_stock_item_updated_at()`, security invoker, `search_path = pg_catalog`) |
| `orders_release_stock_on_cancel` | `orders` | Kembalikan reservasi stok saat `confirmed → cancelled` (`release_stock_on_order_cancel()`) |

Transisi sah: pickup `confirmed → cooking → ready → completed`
(`ready` hanya untuk `fulfillment = pickup`), delivery
`confirmed → cooking → delivering → completed`, `confirmed → cancelled`,
dan `cooking → completed` tetap sah untuk order pickup lama yang sudah
`cooking` sebelum `ready` dipakai.

---

## 11. Index

- `orders (user_id, created_at desc)`.
- `orders (status) where status in ('confirmed','cooking','delivering','ready')`.
- `order_items (order_id)`, `order_item_options (order_item_id)`.
- `cart_items (cart_id)`, `cart_item_options (cart_item_id)`.
- `addresses (user_id)` + unik parsial alamat utama.
- `menus (category_id, sort_order)`, `menu_options (menu_id)`.

---

## 12. Seed

- `supabase/seed.sql` memuat kategori, menu, grup opsi, opsi, tautan menu-opsi,
  dan satu baris `outlets` dari data mock yang ada.
- Harga dan teks mengikuti mock; gambar memakai remote URL stabil.
- Seed hanya untuk `dev`. Seed produksi dijalankan pengguna sekali.
- Placeholder ongkir: `delivery_fee_flat = 8000`, `service_fee = 2000`,
  `max_delivery_km = 8`, `free_delivery_min = 50000`, `delivery_enabled = false`.

---

## 13. Verifikasi

Jalankan di project `dev`, di dalam transaksi, lalu `rollback`. Ganti `<uuid>`
dengan user uji.

```sql
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<uuid-user-a>","role":"authenticated"}';

-- 1. User hanya melihat pesanannya sendiri.
select count(*) from orders;                      -- harus = jumlah milik A

-- 2. User tidak bisa mengubah total/status.
update orders set total = 1 where user_id = auth.uid();  -- harus 0 baris / ditolak

-- 3. User tidak bisa menaikkan role sendiri.
update profiles set role = 'owner' where id = auth.uid(); -- harus ditolak

rollback;
```

```sql
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<uuid-kasir>","role":"authenticated"}';

-- 4. Kasir tidak bisa menghapus pesanan.
delete from orders where id = '<order-id>';        -- harus 0 baris / ditolak

rollback;
```

```sql
begin;
set local role anon;

-- 5. Anon tidak bisa membaca data transaksi.
select count(*) from orders;                       -- harus permission denied

rollback;
```

```sql
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<uuid-user-b>","role":"authenticated"}';

-- 6. User B tidak bisa membaca cart/alamat user A.
select count(*) from carts;                        -- 0
select count(*) from addresses;                    -- 0
select count(*) from cart_lines;                   -- 0

rollback;
```

Harga cart dan alamat dapat diuji di transaksi yang di-rollback:

```sql
begin;
-- menu 15.000 + opsi delta 3.000, qty menu 2.
select public.menu_unit_price(
  (select id from menus where slug = 'minas'),
  '[{"option_id":"<id-opsi-sosis-bakar>","quantity":1}]'::jsonb
);                                                 -- 18000
select unit_price, line_total from cart_lines
where cart_item_id = '<cart-item-id>';              -- 18000, 36000
rollback;
```

Tanpa Docker, verifikasi ini manual. Catat hasilnya di laporan; jangan mengklaim
RLS teruji tanpa menjalankannya.
