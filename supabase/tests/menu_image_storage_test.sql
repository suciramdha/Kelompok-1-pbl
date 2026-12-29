-- Verifikasi bucket dan policy foto menu sesudah migrasi diterapkan.
-- Jalankan utuh; transaksi selalu rollback dan tidak meninggalkan objek.
--
-- Prasyarat: ada tepat akun owner dan akun non-owner di profiles dev.
-- Script hanya membuat metadata storage.objects di dalam transaksi;
-- tidak mengupload file dan tidak mengubah menus.image_url.
-- Delete langsung storage.objects sengaja tidak diuji karena Supabase
-- protect_delete melarangnya; policy delete/update diverifikasi dari
-- pg_policies dan rollback membersihkan metadata tes.
begin;

do $$
declare
  v_bucket storage.buckets%rowtype;
  v_owner_id uuid;
  v_non_owner_id uuid;
  v_path constant text :=
    'menus/00000000-0000-4000-8000-000000000001.jpg';
  v_rejected boolean;
begin
  select *
    into v_bucket
  from storage.buckets
  where id = 'menu-images';

  if v_bucket.id is null then
    raise exception 'menu-images bucket missing';
  end if;
  if not v_bucket.public then
    raise exception 'menu-images bucket must be public for catalog reads';
  end if;
  if v_bucket.file_size_limit <> 2097152 then
    raise exception 'menu-images file size limit must be 2 MB';
  end if;
  if v_bucket.allowed_mime_types is distinct from
      array['image/jpeg', 'image/png', 'image/webp'] then
    raise exception 'menu-images mime allowlist mismatch: %',
      v_bucket.allowed_mime_types;
  end if;

  if (
    select count(*)
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and (
        (policyname = 'menu images owner select' and cmd = 'SELECT'
          and roles = array['authenticated']::name[]
          and qual like '%menu-images%' and qual like '%is_owner%')
        or (policyname = 'menu images owner insert' and cmd = 'INSERT'
          and roles = array['authenticated']::name[]
          and with_check like '%menu-images%'
          and with_check like '%is_owner%'
          and with_check like '%menus/%')
        or (policyname = 'menu images owner update' and cmd = 'UPDATE'
          and roles = array['authenticated']::name[]
          and qual like '%menu-images%' and qual like '%is_owner%'
          and qual like '%menus/%'
          and with_check like '%menu-images%'
          and with_check like '%is_owner%'
          and with_check like '%menus/%')
        or (policyname = 'menu images owner delete' and cmd = 'DELETE'
          and roles = array['authenticated']::name[]
          and qual like '%menu-images%' and qual like '%is_owner%'
          and qual like '%menus/%')
      )
  ) <> 4 then
    raise exception 'menu image owner policies incomplete or incorrect';
  end if;

  select id into v_owner_id
  from public.profiles
  where role = 'owner'
  order by created_at
  limit 1;

  select id into v_non_owner_id
  from public.profiles
  where role <> 'owner'
  order by created_at
  limit 1;

  if v_owner_id is null or v_non_owner_id is null then
    raise exception 'test prerequisite missing: owner and non-owner profiles';
  end if;

  -- Non-owner tidak boleh insert walaupun path dan bucket benar.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_non_owner_id, 'role', 'authenticated')::text,
    true
  );
  perform set_config('role', 'authenticated', true);
  v_rejected := false;
  begin
    insert into storage.objects (bucket_id, name, owner)
    values ('menu-images', v_path, v_non_owner_id);
  exception when insufficient_privilege or check_violation then
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'non-owner insert unexpectedly allowed';
  end if;

  -- Owner boleh insert path UUID yang sah.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_owner_id, 'role', 'authenticated')::text,
    true
  );
  insert into storage.objects (bucket_id, name, owner)
  values ('menu-images', v_path, v_owner_id);

  -- Owner tetap tidak boleh memakai nama asli/path bebas.
  v_rejected := false;
  begin
    insert into storage.objects (bucket_id, name, owner)
    values ('menu-images', 'menus/foto-asli.jpg', v_owner_id);
  exception when insufficient_privilege or check_violation then
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'owner invalid path unexpectedly allowed';
  end if;

  -- Metadata tes terlihat owner; rollback membersihkannya. Delete
  -- langsung tidak dilakukan karena protect_delete Supabase melarangnya,
  -- policy delete sudah diverifikasi di pg_policies di atas.
  if not exists (
    select 1 from storage.objects
    where bucket_id = 'menu-images' and name = v_path
  ) then
    raise exception 'owner cannot see inserted test object';
  end if;

  perform set_config('role', 'postgres', true);
end;
$$;

rollback;
