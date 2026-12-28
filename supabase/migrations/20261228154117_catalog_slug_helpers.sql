-- Slug katalog dibuat server dan immutable.
--
-- Urutan rollout yang aman:
--   1. Terapkan migrasi ini lebih dulu. Aplikasi lama yang masih mengirim
--      slug tetap bisa insert/update; slug kirimannya diabaikan dan slug lama
--      dipertahankan.
--   2. Rilis Flutter baru yang tidak lagi mengirim slug.
--   3. Column privilege untuk menutup kolom slug dari authenticated adalah
--      migrasi lanjutan sesudah aplikasi baru terpasang. Sengaja tidak
--      dimasukkan di sini agar aplikasi lama tidak patah.
--
-- Slug existing tidak diregenerate. Ini penting karena slug menu dipakai
-- route/Pesan Lagi, slug kategori dipakai presentasi Beranda, dan slug
-- kuah/level-pedas/suhu/topping-*/level-N dipakai logika racikan.
--
-- Jalur seed/service: hanya current_user database/service
-- (postgres/service_role/supabase_admin) yang boleh mempertahankan slug
-- eksplisit. PostgREST owner berjalan sebagai authenticated, sehingga owner
-- tidak bisa memalsukan jalur ini dari aplikasi/API. Seed harus dijalankan
-- sebagai role database/service, bukan sebagai authenticated owner.

create or replace function public.catalog_slug_base(
  p_name text,
  p_fallback text
)
returns text
language plpgsql
immutable
set search_path = pg_catalog
as $$
declare
  v_slug text;
begin
  v_slug := lower(btrim(coalesce(p_name, '')));

  -- Transliterasi Latin umum tanpa bergantung extension unaccent.
  v_slug := replace(v_slug, 'ß', 'ss');
  v_slug := replace(v_slug, 'æ', 'ae');
  v_slug := replace(v_slug, 'œ', 'oe');
  v_slug := replace(v_slug, 'ø', 'o');
  v_slug := replace(v_slug, 'đ', 'd');
  v_slug := replace(v_slug, 'ð', 'd');
  v_slug := replace(v_slug, 'ł', 'l');
  v_slug := replace(v_slug, 'þ', 'th');
  v_slug := translate(
    v_slug,
    'àáâãäåāăąǎȁȃạảấầẩẫậắằẳẵặçćĉċčďèéêëēĕėęěȅȇẹẻẽếềểễệĝğġģĥħìíîïĩīĭįıǐȉȋịỉĵķĺļľŀñńņňòóôõöōŏőǒȍȏọỏốồổỗộớờởỡợŕŗřśŝşšșţťŧțùúûüũūŭůűųǔȕȗụủứừửữựýÿŷźżž',
    'aaaaaaaaaaaaaaaaaaaaaaaacccccdeeeeeeeeeeeeeeeeeeegggghhiiiiiiiiiiiiiijkllllnnnnooooooooooooooooooooooorrrsssssttttuuuuuuuuuuuuuuuuuuuuyyyzzz'
  );

  v_slug := regexp_replace(v_slug, '[^a-z0-9]+', '-', 'g');
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');

  if v_slug = '' then
    v_slug := p_fallback;
  end if;

  if char_length(v_slug) > 80 then
    v_slug := regexp_replace(left(v_slug, 80), '-+$', '');
    -- Potong di batas kata bila masih menyisakan slug yang cukup bermakna.
    if position('-' in reverse(v_slug)) > 0
       and char_length(v_slug) - position('-' in reverse(v_slug)) >= 40 then
      v_slug := left(
        v_slug,
        char_length(v_slug) - position('-' in reverse(v_slug))
      );
    end if;
  end if;

  return v_slug;
end;
$$;

create or replace function public.catalog_slug_is_reserved(p_slug text)
returns boolean
language sql
immutable
set search_path = pg_catalog
as $$
  select p_slug = any (array[
    'all', 'new', 'edit', 'owner', 'kasir', 'menu', 'customize',
    'admin', 'api', 'login'
  ]);
$$;

create or replace function public.catalog_slug_candidate(
  p_base text,
  p_suffix integer
)
returns text
language plpgsql
immutable
set search_path = pg_catalog
as $$
declare
  v_suffix text := case when p_suffix = 1 then '' else '-' || p_suffix end;
  v_base text := p_base;
begin
  if char_length(v_base) + char_length(v_suffix) > 80 then
    v_base := regexp_replace(
      left(v_base, 80 - char_length(v_suffix)),
      '-+$',
      ''
    );
  end if;
  return v_base || v_suffix;
end;
$$;

