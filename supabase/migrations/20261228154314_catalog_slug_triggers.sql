create or replace function public.guard_catalog_slug_immutable()
returns trigger
language plpgsql
set search_path = public, pg_catalog
as $$
begin
  new.name := btrim(new.name);
  -- Rename boleh, slug tidak. Aplikasi lama yang masih mengirim slug pada
  -- update tetap bekerja karena nilainya dipaksa kembali ke slug lama.
  new.slug := old.slug;
  return new;
end;
$$;

-- Helper deterministik ini dipanggil dari trigger invoker, jadi authenticated
-- perlu EXECUTE. Isinya tidak membaca data dan tidak memberi jalan menulis.
revoke all on function public.catalog_slug_base(text, text)
  from public, anon;
grant execute on function public.catalog_slug_base(text, text)
  to authenticated;
revoke all on function public.catalog_slug_is_reserved(text)
  from public, anon;
grant execute on function public.catalog_slug_is_reserved(text)
  to authenticated;
revoke all on function public.catalog_slug_candidate(text, integer)
  from public, anon;
grant execute on function public.catalog_slug_candidate(text, integer)
  to authenticated;
revoke all on function public.assign_catalog_slug()
  from public, anon, authenticated;
revoke all on function public.guard_catalog_slug_immutable()
  from public, anon, authenticated;

drop trigger if exists categories_assign_slug on public.categories;
create trigger categories_assign_slug
  before insert on public.categories
  for each row execute function public.assign_catalog_slug();
drop trigger if exists categories_guard_slug on public.categories;
create trigger categories_guard_slug
  before update on public.categories
  for each row execute function public.guard_catalog_slug_immutable();

drop trigger if exists menus_assign_slug on public.menus;
create trigger menus_assign_slug
  before insert on public.menus
  for each row execute function public.assign_catalog_slug();
drop trigger if exists menus_guard_slug on public.menus;
create trigger menus_guard_slug
  before update on public.menus
  for each row execute function public.guard_catalog_slug_immutable();

drop trigger if exists option_groups_assign_slug on public.option_groups;
create trigger option_groups_assign_slug
  before insert on public.option_groups
  for each row execute function public.assign_catalog_slug();
drop trigger if exists option_groups_guard_slug on public.option_groups;
create trigger option_groups_guard_slug
  before update on public.option_groups
  for each row execute function public.guard_catalog_slug_immutable();

drop trigger if exists options_assign_slug on public.options;
create trigger options_assign_slug
  before insert on public.options
  for each row execute function public.assign_catalog_slug();
drop trigger if exists options_guard_slug on public.options;
create trigger options_guard_slug
  before update on public.options
  for each row execute function public.guard_catalog_slug_immutable();

