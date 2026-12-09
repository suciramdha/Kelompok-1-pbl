-- M4 — invariant satu alamat utama per user dijaga di database.
-- Trigger berjalan sebagai invoker (tanpa security definer); RLS tetap berlaku.

-- Menurunkan alamat utama lain milik user yang sama sebelum baris baru/ubah
-- disimpan. Sub-update ini memicu trigger yang sama, tetapi baris yang
-- diturunkan sudah bukan primary sehingga berhenti di situ.
create or replace function public.enforce_single_primary_address()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.is_primary then
    update public.addresses
    set is_primary = false
    where user_id = new.user_id
      and id <> new.id
      and is_primary;
  end if;

  return new;
end;
$$;

create trigger addresses_enforce_single_primary
  before insert or update on public.addresses
  for each row execute function public.enforce_single_primary_address();

-- Mempromosikan alamat tertua bila user tidak lagi punya alamat utama.
-- Guard auth.uid() mencegah kegagalan RLS saat cascade dari dashboard/staf,
-- yang tidak punya policy update pada alamat user lain.
create or replace function public.promote_primary_address()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if old.user_id is distinct from auth.uid() then
    return old;
  end if;

  if exists (
    select 1
    from public.addresses
    where user_id = old.user_id
      and is_primary
  ) then
    return old;
  end if;

  update public.addresses
  set is_primary = true
  where id = (
    select id
    from public.addresses
    where user_id = old.user_id
    order by created_at, id
    limit 1
  );

  return old;
end;
$$;

create trigger addresses_promote_primary
  after delete on public.addresses
  for each row execute function public.promote_primary_address();
