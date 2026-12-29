-- Upload foto profil pengguna.
--
-- Status: BELUM diterapkan ke Supabase dev/production. File ini hanya
-- migrasi lokal; jangan menganggap bucket `profile-images` sudah ada.
--
-- Gerbang penerapan (manual, oleh pemilik akun Supabase):
--   1. Buka Supabase Dashboard proyek dev, menu SQL Editor, query baru.
--   2. Tempel seluruh isi file ini apa adanya, lalu Run satu kali.
--      Script idempoten: bucket di-upsert dan policy dibuat ulang.
--   3. Verifikasi di Dashboard > Storage: bucket `profile-images` ada,
--      public, batas file 2 MB, MIME hanya JPEG/PNG/WebP.
--   4. Verifikasi policy di Dashboard > Storage > Policies (atau
--      pg_policies untuk storage.objects): empat policy
--      "profile images own select/insert/update/delete", semuanya
--      untuk role authenticated.
--   5. Jalankan supabase/tests/profile_image_storage_test.sql utuh di
--      SQL Editor; transaksi selalu rollback dan tidak meninggalkan
--      objek. Hasil sukses tanpa error berarti bucket dan policy benar.
--   6. Baru sesudah itu uji upload/ganti/hapus foto profil dari aplikasi
--      (Chrome lalu HP fisik) dengan akun tes, bukan akun utama.
-- Sampai langkah di atas selesai, simpan profil tanpa ganti foto tetap
-- jalan, tetapi upload foto baru akan gagal di Storage.
--
-- Bucket publik hanya untuk membaca foto profil lewat URL. Insert,
-- update, delete, dan listing metadata dikunci untuk authenticated
-- pemilik foldernya sendiri. Path wajib
-- avatars/<auth.uid()>/<uuid-v4>.<jpg|png|webp>; nama file asli tidak
-- dipakai. Bucket `menu-images` tidak dipakai karena policy-nya khusus
-- owner katalog.

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'profile-images',
  'profile-images',
  true,
  2097152,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set name = excluded.name,
    public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "profile images own select" on storage.objects;
drop policy if exists "profile images own insert" on storage.objects;
drop policy if exists "profile images own update" on storage.objects;
drop policy if exists "profile images own delete" on storage.objects;

-- Select hanya untuk listing/metadata folder sendiri. Pembacaan file
-- profil tetap lewat public URL bucket publik, bukan enumerasi
-- storage.objects milik pengguna lain.
create policy "profile images own select"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-images'
  and name ~ ('^avatars/' || auth.uid()::text ||
    '/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$')
);

create policy "profile images own insert"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'profile-images'
  and name ~ ('^avatars/' || auth.uid()::text ||
    '/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$')
);

create policy "profile images own update"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'profile-images'
  and name ~ ('^avatars/' || auth.uid()::text ||
    '/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$')
)
with check (
  bucket_id = 'profile-images'
  and name ~ ('^avatars/' || auth.uid()::text ||
    '/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$')
);

create policy "profile images own delete"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'profile-images'
  and name ~ ('^avatars/' || auth.uid()::text ||
    '/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$')
);
