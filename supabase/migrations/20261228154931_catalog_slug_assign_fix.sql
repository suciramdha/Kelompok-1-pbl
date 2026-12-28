-- Koreksi assign_catalog_slug: record NEW tabel non-options tidak punya
-- group_id, jadi scope lock opsi dihitung di variabel sebelum loop.
-- Tanpa ini insert categories/menus/option_groups gagal 42703.

create or replace function public.assign_catalog_slug()
returns trigger
language plpgsql
set search_path = public, pg_catalog
as $$
declare
  v_privileged boolean :=
    current_user in ('postgres', 'service_role', 'supabase_admin');
  v_fallback text;
  v_base text;
  v_candidate text;
  v_suffix integer := 1;
  v_parent_group_slug text;
  v_lock_scope text := '';
  v_taken boolean;
begin
  new.name := btrim(new.name);

  -- Seed/service boleh mempertahankan slug eksplisit yang valid. Jalur ini
  -- tidak bisa dipakai authenticated owner karena current_user PostgREST
  -- adalah authenticated, bukan role database/service di atas.
  if v_privileged
     and new.slug is not null
     and btrim(new.slug::text) <> '' then
    new.slug := lower(btrim(new.slug::text))::extensions.citext;
    return new;
  end if;

  v_fallback := case tg_table_name
    when 'categories' then 'kategori'
    when 'menus' then 'menu'
    when 'option_groups' then 'grup-opsi'
    when 'options' then 'opsi'
    else 'item'
  end;
  v_base := public.catalog_slug_base(new.name, v_fallback);

  -- Grup baru tidak boleh mengambil awalan semantik topping-*. Suffix saja
  -- tidak cukup karena topping-frozen-2 tetap dikenali sebagai topping.
  if tg_table_name = 'option_groups' and v_base like 'topping-%' then
    v_base := 'grup-' || v_base;
  end if;

  if tg_table_name = 'options' then
    select og.slug::text
      into v_parent_group_slug
      from public.option_groups og
     where og.id = new.group_id;
    v_lock_scope := new.group_id::text || ':';
  end if;

  loop
    v_candidate := public.catalog_slug_candidate(v_base, v_suffix);

    -- Kunci kandidat sebelum cek keberadaan. Ini menutup race nama sama dan
    -- tabrakan tidak langsung, misalnya "Foo" kedua dan "Foo 2" yang sama-
    -- sama mengincar foo-2. Lock dilepas otomatis di akhir transaksi.
    perform pg_advisory_xact_lock(
      hashtextextended(
        tg_table_name || ':' || v_lock_scope || v_candidate,
        0
      )
    );

    v_taken := public.catalog_slug_is_reserved(v_candidate)
      or (
        tg_table_name = 'categories'
        and v_candidate = any (array['seblak', 'makanan', 'cemilan', 'minuman'])
      )
      or (
        tg_table_name = 'menus'
        and v_candidate = any (array[
          'seblak-prasmanan-komplit', 'seblak-prasmanan', 'seblak-komplit'
        ])
      )
      or (
        tg_table_name = 'option_groups'
        and v_candidate = any (array['kuah', 'level-pedas', 'suhu', 'topping'])
      )
      or (
        tg_table_name = 'options'
        and coalesce(v_parent_group_slug, '') <> 'level-pedas'
        and v_candidate ~ '^level-[0-9]+$'
      );

    if not v_taken then
      if tg_table_name = 'categories' then
        select exists (
          select 1 from public.categories where slug = v_candidate::extensions.citext
        ) into v_taken;
      elsif tg_table_name = 'menus' then
        select exists (
          select 1 from public.menus where slug = v_candidate::extensions.citext
        ) into v_taken;
      elsif tg_table_name = 'option_groups' then
        select exists (
          select 1 from public.option_groups where slug = v_candidate::extensions.citext
        ) into v_taken;
      elsif tg_table_name = 'options' then
        select exists (
          select 1
            from public.options
           where group_id = new.group_id
             and slug = v_candidate::extensions.citext
        ) into v_taken;
      end if;
    end if;

    exit when not v_taken;
    v_suffix := v_suffix + 1;
  end loop;

  new.slug := v_candidate::extensions.citext;
  return new;
end;
$$;

