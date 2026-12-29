-- Verifikasi bucket dan policy foto profil sesudah migrasi
-- 20261229232400_profile_image_storage.sql diterapkan lewat Dashboard.
-- Jalankan utuh; transaksi selalu rollback dan tidak meninggalkan objek.
--
-- Prasyarat: ada minimal dua baris profiles di dev (pemilik dan pengguna
-- lain). Script hanya membuat metadata storage.objects di dalam
-- transaksi; tidak mengupload file dan tidak mengubah profiles.avatar_url.
-- Delete langsung storage.objects sengaja tidak diuji karena Supabase
-- protect_delete melarangnya; policy delete/update diverifikasi dari
-- pg_policies dan rollback membersihkan metadata tes.
begin;

do $$
declare
  v_bucket storage.buckets%rowtype;
  v_user_id uuid;
  v_other_id uuid;
  v_path text;
  v_other_path text;
  v_rejected boolean;
begin
  select *
    into v_bucket
  from storage.buckets
  where id = 'profile-images';

  if v_bucket.id is null then
    raise exception 'profile-images bucket missing';
  end if;
  if not v_bucket.public then
    raise exception 'profile-images bucket must be public for avatar reads';
  end if;
  if v_bucket.file_size_limit <> 2097152 then
    raise exception 'profile-images file size limit must be 2 MB';
  end if;
  if v_bucket.allowed_mime_types is distinct from
      array['image/jpeg', 'image/png', 'image/webp'] then
    raise exception 'profile-images mime allowlist mismatch: %',
      v_bucket.allowed_mime_types;
  end if;

  if (
    select count(*)
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and (
        (policyname = 'profile images own select' and cmd = 'SELECT'
          and roles = array['authenticated']::name[]
          and qual like '%profile-images%' and qual like '%avatars/%'
          and qual like '%uid%')
        or (policyname = 'profile images own insert' and cmd = 'INSERT'
          and roles = array['authenticated']::name[]
          and with_check like '%profile-images%'
          and with_check like '%avatars/%'
          and with_check like '%uid%')
        or (policyname = 'profile images own update' and cmd = 'UPDATE'
          and roles = array['authenticated']::name[]
          and qual like '%profile-images%' and qual like '%avatars/%'
          and qual like '%uid%'
          and with_check like '%profile-images%'
          and with_check like '%avatars/%'
          and with_check like '%uid%')
        or (policyname = 'profile images own delete' and cmd = 'DELETE'
          and roles = array['authenticated']::name[]
          and qual like '%profile-images%' and qual like '%avatars/%'
          and qual like '%uid%')
      )
  ) <> 4 then
    raise exception 'profile image own-folder policies incomplete or incorrect';
  end if;

  select id into v_user_id
  from public.profiles
  order by created_at
  limit 1;

  select id into v_other_id
  from public.profiles
  where id <> v_user_id
  order by created_at
  limit 1;

  if v_user_id is null or v_other_id is null then
    raise exception 'test prerequisite missing: two profiles';
  end if;

  v_path := 'avatars/' || v_user_id::text ||
    '/00000000-0000-4000-8000-000000000001.jpg';
  v_other_path := 'avatars/' || v_other_id::text ||
    '/00000000-0000-4000-8000-000000000001.jpg';

  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_id, 'role', 'authenticated')::text,
    true
  );
  perform set_config('role', 'authenticated', true);

  -- Folder pengguna lain tidak boleh diisi walaupun path-nya sah.
  v_rejected := false;
  begin
    insert into storage.objects (bucket_id, name, owner)
    values ('profile-images', v_other_path, v_user_id);
  exception when insufficient_privilege or check_violation then
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'insert into another user folder unexpectedly allowed';
  end if;

  -- Nama file asli/path bebas tetap ditolak di folder sendiri.
  v_rejected := false;
  begin
    insert into storage.objects (bucket_id, name, owner)
    values (
      'profile-images',
      'avatars/' || v_user_id::text || '/foto-asli.jpg',
      v_user_id
    );
  exception when insufficient_privilege or check_violation then
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'invalid avatar path unexpectedly allowed';
  end if;

  -- Path UUID sah di folder sendiri boleh.
  insert into storage.objects (bucket_id, name, owner)
  values ('profile-images', v_path, v_user_id);

  if not exists (
    select 1 from storage.objects
    where bucket_id = 'profile-images' and name = v_path
  ) then
    raise exception 'owner cannot see inserted test object';
  end if;

  -- Pengguna lain tidak melihat metadata folder pemilik.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_other_id, 'role', 'authenticated')::text,
    true
  );
  if exists (
    select 1 from storage.objects
    where bucket_id = 'profile-images' and name = v_path
  ) then
    raise exception 'other user can see owner avatar metadata';
  end if;

  perform set_config('role', 'postgres', true);
end;
$$;

rollback;
