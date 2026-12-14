# Backend Rules — Supabase

> Aturan untuk semua task data, skema, auth, dan query. Baca `AGENTS.md` lebih
> dulu. Bentuk tabel dan policy ada di `docs/architecture/data-model.md`.
> Proyek memakai Supabase (Postgres, Auth, Realtime, RLS) tanpa Docker.

**Dokumen terkait:**

- `docs/architecture/README.md` — role, alur, environment, batasan pilot
- `docs/architecture/data-model.md` — tabel, kolom, RLS matrix, RPC
- `docs/rules/flutter.md` — repository, provider, testing
- `docs/tasks/backend/README.md` — milestone M0–M7

---

## 1. Environment & alur migrasi

| Environment | Kegunaan | Akses agent | Project ref |
| --- | --- | --- | --- |
| `dev` | Migrasi, seed, verifikasi, uji query | Baca + tulis | `gvhnomsathpsrxwmyduf` |
| `prod` | Data pelanggan nyata | **Baca saja** | belum disediakan |

Alur wajib:

1. `supabase migration new <nama_snake_case>` membuat file kosong.
2. Tulis DDL **hanya** di file migrasi; jangan mengubah skema lewat dashboard.
3. Terapkan ke `dev` dengan `supabase db push --remote`.
4. Verifikasi query di `docs/architecture/data-model.md` §Verifikasi.
5. Serahkan perintah dan file yang sama ke pengguna untuk `prod`.

Aturan:

- **DILARANG** menjalankan `apply_migration`/`execute_sql` tulis ke `prod` dari
  agent, termasuk `drop`, `delete`, `truncate`, atau perubahan policy.
- Migrasi yang sudah diterapkan tidak diedit; buat migrasi baru.
- Seed produksi dipisah dari seed pengembangan (`supabase/seed.sql` hanya dev).
- Tanpa Docker: tidak ada `supabase start`, `db reset`, atau `test db` lokal.
  Verifikasi memakai project `dev` dan transaksi yang di-rollback.

**MCP Supabase** menunjuk ke `dev`. Batasannya:

- `apply_migration` dan `execute_sql` **bukan** jalur DDL; DDL hanya lewat file
  di `supabase/migrations/` lalu `supabase db push --remote`.
- `execute_sql` hanya untuk query di `docs/architecture/data-model.md`
  §Verifikasi, di dalam `begin; ... rollback;`.
- MCP tidak pernah diarahkan ke `prod` dengan akses tulis.

---

## 2. Struktur folder

```text
supabase/
  config.toml
  migrations/
    <timestamp>_<nama>.sql
  seed.sql
  README.md            # alur migrasi + query verifikasi manual
```

Kode Flutter:

```text
lib/core/supabase/
  supabase_client.dart     # client + loader config (define / asset dev)
features/<fitur>/
  data/
    models/                # DTO manual + fromRow/toMap
    repositories/          # implementasi Supabase
  domain/
    entities/              # model domain/view model
    repositories/          # interface
  presentation/
```

Typegen Dart belum tersedia di Supabase CLI 3.5.0. DTO tidak digenerate; tulis
manual di `data/models/` dengan `fromRow`/`toMap` dan jangan menambah dependency
codegen.

---

## 3. Penamaan & tipe

- Tabel `snake_case` plural: `menu_items`, `order_items`.
- Kolom `snake_case`; foreign key `<tabel_singular>_id`.
- Primary key `uuid` (`gen_random_uuid()`), bukan integer berurutan.
- Uang: `integer` rupiah penuh. **DILARANG** `float`/`double` untuk uang.
- Waktu: `timestamptz` dengan `now()`; jangan `timestamp` tanpa zona.
- Enum Postgres untuk nilai tertutup (`order_status`, `payment_status`,
  `user_role`, `fulfillment`, `payment_method`, `option_group_type`).
- Teks yang dibandingkan tanpa peduli huruf besar: `citext` (extension
  `citext`).
- Snapshot memakai akhiran `_snapshot`; jangan menamainya sama dengan kolom
  master.
- Setiap tabel punya `created_at`; tabel yang bisa berubah punya `updated_at`
  lewat trigger `set_updated_at()`.

---

## 4. RLS

- **RLS wajib `enable`** di setiap tabel, termasuk tabel yang "cuma dilihat
  staf". Tanpa policy, akses ditolak.
- Policy ditulis eksplisit per operasi (`select`, `insert`, `update`,
  `delete`); jangan mengandalkan satu policy `for all`.
- Helper role memakai fungsi `security definer` agar tidak rekursi:
  `is_staff()`, `is_owner()`. Keduanya membaca `profiles.role` milik
  `auth.uid()`.
- `anon` hanya boleh `select` katalog: `categories`, `menus`, `option_groups`,
  `options`, `menu_option_groups`, `menu_options`, `outlets`.
- Data transaksi (`addresses`, `carts`, `orders`, `payments`, dan turunannya)
  tidak boleh dibaca `anon`.
- Insert `orders` tidak punya policy langsung; hanya lewat RPC
  `create_order` (`security definer`).
- User tidak boleh mengubah `profiles.role`; perubahan role hanya oleh owner
  lewat fungsi/trigger penjaga.
- Setiap policy baru wajib diuji manual dengan query di
  `docs/architecture/data-model.md` §Verifikasi.

---

## 5. RPC & trigger

- Semua mutasi yang melibatkan uang, stok, atau status berjalan lewat RPC
  `security definer`, bukan insert/update langsung dari client.
- `create_order` menghitung ulang harga dari `menus` + `options`, memvalidasi
  `is_available`, menghitung ongkir haversine, menolak fulfillment yang belum
  aktif, dan menulis order + item + opsi + payment + history dalam satu
  transaksi.
- Trigger `validate_order_transition` menolak transisi status ilegal untuk
  **semua** aktor, termasuk service role dari dashboard.
- Trigger `log_order_status` menulis `order_status_history` setiap status
  berubah, dengan `changed_by = auth.uid()` (null untuk dashboard).
- `next_order_number()` membuat nomor `SLK-YYYYMMDD-NNN` dari counter harian;
  jangan memakai `count(*)` (rawan duplikat saat konkuren).
- RPC wajib `set search_path = public` dan memeriksa `auth.uid()` sendiri;
  jangan mengandalkan RLS di dalam fungsi `security definer`.

---

## 6. Snapshot vs referensi

- Master (menu, opsi, kategori, outlet) ternormalisasi dan boleh berubah.
- Transaksi menyimpan snapshot: nama menu, harga satuan, label opsi, delta
  harga, dan alamat kirim **saat itu**.
- Tetap simpan `menu_id` di `order_items` sebagai referensi laporan; jika menu
  dihapus, gunakan `on delete set null`, jangan cascade.
- **DILARANG** menghitung ulang total pesanan lama dari harga master.

---

## 7. Secrets & konfigurasi

- Dev: `assets/config/supabase_dev.json` (gitignored, hanya dibaca saat debug)
  menjadi sumber konfigurasi `flutter run` tanpa flag. Build release/CI wajib
  memakai `--dart-define` atau `--dart-define-from-file`.
- Jangan hardcode `SUPABASE_URL`/`SUPABASE_ANON_KEY` di kode dan jangan commit
  file config; yang di-commit hanya `assets/config/supabase_dev.example.json`
  tanpa nilai.
- `service_role` hanya untuk dashboard/CLI di mesin pengguna. **DILARANG** di
  aplikasi, repo, log, atau screenshot.
- `.env`, `.env.*`, `assets/config/supabase_dev.json`, `supabase/.temp/`, dan
  file kunci masuk `.gitignore`.
- Sediakan `.env.example` berisi nama variabel tanpa nilai.
- `anon key` memang publik; keamanan bergantung pada RLS, bukan pada
  kerahasiaan kunci.
- Jangan menaruh data pelanggan (alamat, telepon) di log atau pesan error.

---

## 8. Error contract

- RPC mengembalikan error dengan `raise exception` dan kode yang stabil
  (mis. `P0001` + pesan kunci) atau `detail` terstruktur.
- Repository memetakan error Postgres ke error domain:
  `AuthRequired`, `PermissionDenied`, `NotFound`, `ValidationFailed`,
  `OutOfRange`, `NetworkFailure`.
- Widget hanya melihat error domain; jangan menampilkan pesan mentah Postgres.
- Copy error mengikuti `docs/design/DESIGN.md`; jangan mengarang copy baru di
  repository.

---

## 9. Seed & fixture

- `supabase/seed.sql` mengisi katalog dari mock yang sudah ada; hanya untuk
  `dev`.
- Seed produksi dijalankan sekali oleh pengguna, bukan oleh agent.
- Mock Flutter tetap boleh ada untuk widget test, ditandai
  `// MOCK ONLY`; bukan sumber data aplikasi.
- Gambar seed memakai remote URL stabil (`RemoteImages`); belum ada upload
  Storage.

---

## 10. Verifikasi

Sebelum menyatakan selesai:

1. `supabase db push --remote` ke `dev` berhasil tanpa error.
2. Query verifikasi di `docs/architecture/data-model.md` §Verifikasi dijalankan;
   catat hasilnya di laporan.
3. `flutter analyze` dan `flutter test` bersih.
4. Tidak ada `service_role`, URL project, atau kunci di diff.
5. Perintah untuk `prod` ditulis di laporan; agent tidak menjalankannya.

Tanpa Docker, verifikasi RLS bersifat **manual**. Itu keputusan proyek yang
diterima; jangan mengklaim RLS "teruji" tanpa menjalankan query verifikasi.
