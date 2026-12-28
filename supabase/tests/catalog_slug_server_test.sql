-- Verifikasi slug katalog server-side.
--
-- Jalankan MANUAL sesudah migrasi catalog_slug_helpers/assign/triggers/
-- constraints/assign_fix diterapkan, sebagai role database (postgres)
-- di SQL editor/psql.
-- Seluruh script berada dalam satu transaksi dan diakhiri ROLLBACK.
--
-- Race dua transaksi tidak bisa dibuktikan dalam satu sesi. Desainnya memakai
-- pg_advisory_xact_lock per kandidat sebelum cek unik; uji manual dua sesi:
-- insert nama sama bersamaan harus menghasilkan base dan -2 tanpa error,
-- termasuk pasangan nama "Foo" kedua vs "Foo 2".

begin;

do $$
declare
  v_owner_id uuid;
begin
  select id into v_owner_id
    from public.profiles
   where role = 'owner'
   order by created_at
   limit 1;
  if v_owner_id is null then
    raise exception 'catalog_slug_test: profil owner tidak ditemukan';
  end if;
  perform set_config('request.jwt.claim.sub', v_owner_id::text, true);
  perform set_config(
    'request.jwt.claims',
    jsonb_build_object('sub', v_owner_id, 'role', 'authenticated')::text,
    true
  );
end;
$$;

set local role authenticated;

do $$
declare
  v_category_id uuid;
  v_category_slug text;
  v_menu_id uuid;
  v_menu_slug text;
  v_group_id uuid;
  v_group_slug text;
  v_other_group_id uuid;
  v_option_slug text;
  v_long_slug text;
begin
  -- Kategori: slug palsu dari client diabaikan, aksen ditransliterasi.
  insert into public.categories (slug, name, sort_order, is_active)
  values ('slug-palsu', 'Café Crème', 9991, true)
  returning id, slug::text into v_category_id, v_category_slug;
  if v_category_slug <> 'cafe-creme' then
    raise exception 'kategori slug %, expected cafe-creme', v_category_slug;
  end if;

  -- Duplikat nama bukan error: suffix deterministik.
  insert into public.categories (name, sort_order, is_active)
  values ('Café Crème', 9992, true)
  returning slug::text into v_category_slug;
  if v_category_slug <> 'cafe-creme-2' then
    raise exception 'kategori duplikat slug %, expected cafe-creme-2', v_category_slug;
  end if;

  -- Reserved dan slug presentasi kategori dilindungi.
  insert into public.categories (name, sort_order, is_active)
  values ('All', 9993, true)
  returning slug::text into v_category_slug;
  if v_category_slug <> 'all-2' then
    raise exception 'kategori reserved slug %, expected all-2', v_category_slug;
  end if;
  insert into public.categories (name, sort_order, is_active)
  values ('Cemilan', 9994, true)
  returning slug::text into v_category_slug;
  if v_category_slug <> 'cemilan-2' then
    raise exception 'kategori protected slug %, expected cemilan-2', v_category_slug;
  end if;

  -- Menu: generate, duplikat, rename + percobaan ganti slug langsung.
  insert into public.menus (
    slug, name, category_id, base_price, is_available, is_featured, sort_order
  ) values (
    'slug-palsu', 'Nasi Uji Slug', v_category_id, 1000, true, false, 9991
  )
  returning id, slug::text into v_menu_id, v_menu_slug;
  if v_menu_slug <> 'nasi-uji-slug' then
    raise exception 'menu slug %, expected nasi-uji-slug', v_menu_slug;
  end if;

  insert into public.menus (
    name, category_id, base_price, is_available, is_featured, sort_order
  ) values ('Nasi Uji Slug', v_category_id, 1000, true, false, 9992)
  returning slug::text into v_menu_slug;
  if v_menu_slug <> 'nasi-uji-slug-2' then
    raise exception 'menu duplikat slug %, expected nasi-uji-slug-2', v_menu_slug;
  end if;

  update public.menus
     set name = 'Nama Menu Diganti', slug = 'slug-baru-palsu'
   where id = v_menu_id
  returning slug::text into v_menu_slug;
  if v_menu_slug <> 'nasi-uji-slug' then
    raise exception 'menu rename slug %, expected nasi-uji-slug', v_menu_slug;
  end if;

  -- Grup semantik baru tidak boleh mengambil identitas lama.
  insert into public.option_groups (
    slug, name, type, is_required, min_select, max_select, sort_order
  ) values ('kuah', 'Kuah', 'single', true, 1, 1, 9991)
  returning id, slug::text into v_group_id, v_group_slug;
  if v_group_slug <> 'kuah-2' then
    raise exception 'grup protected slug %, expected kuah-2', v_group_slug;
  end if;

  insert into public.option_groups (
    name, type, is_required, min_select, max_select, sort_order
  ) values ('Topping Frozen Uji', 'multi', false, 0, null, 9992)
  returning id, slug::text into v_other_group_id;
  select slug::text into v_group_slug
    from public.option_groups where id = v_other_group_id;
  if v_group_slug like 'topping-%' then
    raise exception 'grup topping baru mengambil awalan semantik: %', v_group_slug;
  end if;

  -- Opsi unik per grup: nama sama boleh slug sama di grup berbeda,
  -- tetapi mendapat suffix di grup yang sama.
  insert into public.options (group_id, slug, name, sort_order)
  values (v_group_id, 'slug-palsu', 'Telur Uji', 9991)
  returning slug::text into v_option_slug;
  if v_option_slug <> 'telur-uji' then
    raise exception 'opsi slug %, expected telur-uji', v_option_slug;
  end if;
  insert into public.options (group_id, name, sort_order)
  values (v_group_id, 'Telur Uji', 9992)
  returning slug::text into v_option_slug;
  if v_option_slug <> 'telur-uji-2' then
    raise exception 'opsi duplikat slug %, expected telur-uji-2', v_option_slug;
  end if;
  insert into public.options (group_id, name, sort_order)
  values (v_other_group_id, 'Telur Uji', 9991)
  returning slug::text into v_option_slug;
  if v_option_slug <> 'telur-uji' then
    raise exception 'opsi scope grup slug %, expected telur-uji', v_option_slug;
  end if;

  -- level-N hanya sah di grup level-pedas existing.
  insert into public.options (group_id, name, sort_order)
  values (v_group_id, 'Level 9', 9993)
  returning slug::text into v_option_slug;
  if v_option_slug <> 'level-9-2' then
    raise exception 'opsi level protected slug %, expected level-9-2', v_option_slug;
  end if;

  -- Nama simbol saja memakai fallback server; UI owner menolaknya lebih dulu.
  insert into public.options (group_id, name, sort_order)
  values (v_group_id, '🍜🍜', 9994)
  returning slug::text into v_option_slug;
  if v_option_slug <> 'opsi' then
    raise exception 'opsi fallback slug %, expected opsi', v_option_slug;
  end if;

  -- Nama panjang: slug akhir maksimal 80 dan format tetap valid.
  insert into public.categories (name, sort_order, is_active)
  values (repeat('menu panjang ', 9), 9995, true)
  returning slug::text into v_long_slug;
  if char_length(v_long_slug) > 80
     or v_long_slug !~ '^[a-z0-9]+(?:-[a-z0-9]+)*$' then
    raise exception 'slug panjang tidak valid: %', v_long_slug;
  end if;
end;
$$;

reset role;

-- Jalur seed/service: slug eksplisit dipertahankan dan ON CONFLICT tetap
-- idempotent. Blok ini berjalan sebagai role database yang menjalankan
-- script, bukan authenticated owner.
do $$
declare
  v_slug text;
begin
  insert into public.option_groups (
    slug, name, type, is_required, min_select, max_select, sort_order
  ) values ('kuah', 'Pilihan Kuah', 'single', true, 1, 1, 10)
  on conflict (slug) do update set name = excluded.name
  returning slug::text into v_slug;
  if v_slug <> 'kuah' then
    raise exception 'seed slug %, expected kuah', v_slug;
  end if;
end;
$$;

rollback;
