-- Upload foto menu owner.
--
-- Status: diterapkan ke Supabase dev lewat Dashboard 29 Desember 2026.
-- Script verifikasi rollback versi perbaikan sukses lewat Dashboard
-- 29 Desember 2026; tes upload/ganti/hapus foto menu juga lulus.
--
-- Bucket publik hanya untuk membaca foto katalog lewat URL. Insert,
-- update, delete, dan listing metadata dikunci untuk authenticated owner.
-- Path wajib menus/<uuid-v4>.<jpg|png|webp>; nama file asli tidak dipakai.

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'menu-images',
  'menu-images',
  true,
  2097152,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set name = excluded.name,
    public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "menu images owner select" on storage.objects;
drop policy if exists "menu images owner insert" on storage.objects;
drop policy if exists "menu images owner update" on storage.objects;
drop policy if exists "menu images owner delete" on storage.objects;

-- Select hanya untuk listing/metadata owner. Pembacaan file katalog tetap
-- lewat public URL bucket publik, bukan enumerasi storage.objects.
create policy "menu images owner select"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'menu-images'
  and public.is_owner()
);

create policy "menu images owner insert"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'menu-images'
  and public.is_owner()
  and name ~ '^menus/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$'
);

create policy "menu images owner update"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'menu-images'
  and public.is_owner()
  and name ~ '^menus/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$'
)
with check (
  bucket_id = 'menu-images'
  and public.is_owner()
  and name ~ '^menus/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$'
);

create policy "menu images owner delete"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'menu-images'
  and public.is_owner()
  and name ~ '^menus/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.(jpg|png|webp)$'
);
