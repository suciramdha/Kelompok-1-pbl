# Supabase — Lokuak

Alur migrasi dan verifikasi manual project `dev`. Aturan operasional ada di
[`../docs/rules/backend.md`](../docs/rules/backend.md); bentuk skema, RLS, dan
RPC ada di [`../docs/architecture/data-model.md`](../docs/architecture/data-model.md).

**Tanpa Docker.** Tidak ada stack lokal, `supabase start`, `db reset`, atau
`test db`. Semua uji memakai project `dev` di dalam transaksi yang di-rollback.

---

## Environment

| Env | Project ref | Akses agent |
| --- | --- | --- |
| `dev` | `gvhnomsathpsrxwmyduf` | baca + tulis |
| `prod` | belum disediakan | **baca saja** |

Ref disimpan di `.env` sebagai `SUPABASE_PROJECT_ID` (di-gitignore), lalu
di-link sekali per mesin.

---

## Alur migrasi

```bash
supabase link --project-ref "$SUPABASE_PROJECT_ID"
supabase migration new <nama_snake_case>
# tulis DDL hanya di supabase/migrations/<timestamp>_<nama>.sql
supabase db push --remote                       # migrasi saja
supabase db push --remote --include-seed        # migrasi + seed dev
supabase db lint --remote                       # cek fungsi plpgsql
```

Typegen Dart belum tersedia di Supabase CLI 3.5.0 (`gen types dart` gagal
dengan `ChildProcess.spawn`). DTO Supabase ditulis manual di `data/models/`
dengan `fromRow`/`toMap`; jangan menambah dependency codegen.

Aturan:

- DDL **hanya** lewat file migrasi; jangan mengubah skema dari dashboard atau
  `execute_sql`.
- Migrasi yang sudah diterapkan tidak diedit; buat migrasi baru.
- Seed hanya untuk `dev`. Seed produksi dijalankan sekali oleh pengguna setelah
  meninjau isi file.
- Agent tidak menjalankan operasi tulis ke `prod`. Perintah prod ditulis di
  laporan, bukan dieksekusi.

### Perintah prod (untuk pengguna, tidak dijalankan agent)

```bash
supabase link --project-ref <prod-ref>
supabase db push --remote
# lalu jalankan katalog dari supabase/seed.sql sekali, setelah meninjau isinya
```

---

## Seed dev

`supabase/seed.sql` idempoten (upsert) dan berisi katalog dari mock Flutter:
4 kategori, 19 menu, 7 grup opsi, 30 opsi, tautan menu-opsi, dan satu outlet
pickup-only (`delivery_enabled = false`). Gambar memakai remote URL stabil.

---

## Verifikasi RLS (manual)

Siapkan di `dev`: dua akun uji — user A (role `user`) dan kasir (role `kasir`) —
serta satu pesanan milik user A. Ganti `<uuid-user-a>`, `<uuid-kasir>`, dan
`<order-id>` dengan nilai nyata.

Jalankan tiap blok terpisah di SQL editor `dev`, di dalam transaksi, lalu
`rollback`. Jangan menyimpan perubahan uji.

```sql
-- 1–3. User hanya melihat pesanannya sendiri, tidak bisa mengubah uang/status,
--      dan tidak bisa menaikkan role.
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<uuid-user-a>","role":"authenticated"}';

select count(*) from orders;                              -- = jumlah milik A
update orders set total = 1 where user_id = auth.uid();    -- 0 baris
update profiles set role = 'owner' where id = auth.uid();  -- ditolak (42501)

rollback;
```

```sql
-- 4. Kasir tidak bisa menghapus pesanan.
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<uuid-kasir>","role":"authenticated"}';

delete from orders where id = '<order-id>';                -- 0 baris

rollback;
```

```sql
-- 5. Anon tidak bisa membaca data transaksi.
begin;
set local role anon;

select count(*) from orders;                               -- permission denied

rollback;
```

```sql
-- 6. User B tidak bisa membaca cart/alamat user A.
begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"<uuid-user-b>","role":"authenticated"}';

select count(*) from carts;                                -- 0
select count(*) from addresses;                            -- 0
select count(*) from cart_lines;                           -- 0

rollback;
```

Catat hasilnya di laporan. Jangan mengklaim RLS teruji tanpa menjalankan query
ini.
