-- Constraint baru memakai NOT VALID: baris baru/update langsung dijaga,
-- tetapi migrasi tidak gagal hanya karena data lama belum diaudit live.
-- Sesudah audit slug/nama existing bersih, jalankan VALIDATE CONSTRAINT
-- untuk masing-masing constraint di migrasi/operasi lanjutan.
alter table public.categories
  add constraint categories_slug_format_check
  check (
    char_length(slug::text) <= 80
    and slug::text ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'
  ) not valid,
  add constraint categories_name_check
  check (char_length(btrim(name)) between 1 and 120) not valid;

alter table public.menus
  add constraint menus_slug_format_check
  check (
    char_length(slug::text) <= 80
    and slug::text ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'
  ) not valid,
  add constraint menus_name_check
  check (char_length(btrim(name)) between 1 and 120) not valid;

alter table public.option_groups
  add constraint option_groups_slug_format_check
  check (
    char_length(slug::text) <= 80
    and slug::text ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'
  ) not valid,
  add constraint option_groups_name_check
  check (char_length(btrim(name)) between 1 and 120) not valid;

alter table public.options
  add constraint options_slug_format_check
  check (
    char_length(slug::text) <= 80
    and slug::text ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'
  ) not valid,
  add constraint options_name_check
  check (char_length(btrim(name)) between 1 and 120) not valid;

comment on function public.assign_catalog_slug() is
  'Membuat slug katalog server-side saat insert; slug client authenticated diabaikan, seed/service eksplisit dipertahankan.';
comment on function public.guard_catalog_slug_immutable() is
  'Slug katalog immutable; rename nama tidak mengubah slug.';
