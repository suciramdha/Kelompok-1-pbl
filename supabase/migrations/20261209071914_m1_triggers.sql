-- M1 — Trigger: timestamp, profil, transisi status, history, validasi opsi.
-- Daftar trigger ada di docs/architecture/data-model.md §10.

-- ---------------------------------------------------------------- updated_at

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

create trigger addresses_set_updated_at
  before update on public.addresses
  for each row execute function public.set_updated_at();

create trigger carts_set_updated_at
  before update on public.carts
  for each row execute function public.set_updated_at();

create trigger orders_set_updated_at
  before update on public.orders
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------- profil baru

-- auth.users diisi GoTrue; profil dibuat otomatis dengan role paling rendah.
-- Username sengaja tidak diisi di sini agar bentrok unik tidak menggagalkan
-- pendaftaran; username diatur dari layar profil.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name')
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------- penjaga role

-- Hanya owner yang boleh mengubah role. auth.uid() null berarti dashboard /
-- service role (owner membuat akun staf), jadi diizinkan.
create or replace function public.guard_role_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.role is distinct from old.role
     and auth.uid() is not null
     and not public.is_owner() then
    raise exception 'role_change_not_permitted' using errcode = '42501';
  end if;

  return new;
end;
$$;

create trigger profiles_guard_role_change
  before update on public.profiles
  for each row execute function public.guard_role_change();

-- ---------------------------------------------------------------- transisi status

-- confirmed -> cooking -> delivering -> completed
-- confirmed -> cancelled
-- cooking -> completed (pickup: tanpa tahap delivering)
create or replace function public.validate_order_transition()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    if not (
      (old.status = 'confirmed' and new.status in ('cooking', 'cancelled'))
      or (old.status = 'cooking' and new.status in ('delivering', 'completed'))
      or (old.status = 'delivering' and new.status = 'completed')
    ) then
      raise exception 'invalid_order_transition: % -> %', old.status, new.status
        using errcode = 'P0001';
    end if;
  end if;

  return new;
end;
$$;

create trigger orders_validate_transition
  before update on public.orders
  for each row execute function public.validate_order_transition();

-- ---------------------------------------------------------------- history status

-- Mencatat status awal (from_status null) dan setiap perubahan status.
-- changed_by null berarti perubahan dari dashboard / service role.
create or replace function public.log_order_status()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.order_status_history (order_id, from_status, to_status, changed_by)
    values (new.id, null, new.status, auth.uid());
  elsif new.status is distinct from old.status then
    insert into public.order_status_history (order_id, from_status, to_status, changed_by)
    values (new.id, old.status, new.status, auth.uid());
  end if;

  return new;
end;
$$;

create trigger orders_log_status
  after insert or update on public.orders
  for each row execute function public.log_order_status();

-- ---------------------------------------------------------------- kunci kolom uang

-- Staf (kasir) boleh mengubah status dan catatan, tetapi tidak nominal atau
-- identitas pesanan. Owner dan dashboard (auth.uid() null) bebas.
create or replace function public.guard_order_money()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null and not public.is_owner() then
    if new.subtotal is distinct from old.subtotal
       or new.delivery_fee is distinct from old.delivery_fee
       or new.service_fee is distinct from old.service_fee
       or new.total is distinct from old.total
       or new.user_id is distinct from old.user_id
       or new.outlet_id is distinct from old.outlet_id
       or new.order_number is distinct from old.order_number
       or new.fulfillment is distinct from old.fulfillment
       or new.payment_method is distinct from old.payment_method then
      raise exception 'order_financial_fields_immutable' using errcode = '42501';
    end if;
  end if;

  return new;
end;
$$;

create trigger orders_guard_money
  before update on public.orders
  for each row execute function public.guard_order_money();

-- ---------------------------------------------------------------- validasi menu-opsi

-- Opsi hanya boleh ditawarkan menu jika grupnya ditautkan ke menu tersebut.
create or replace function public.validate_menu_option()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1
    from public.menu_option_groups mog
    join public.options o on o.group_id = mog.group_id
    where mog.menu_id = new.menu_id
      and o.id = new.option_id
  ) then
    raise exception 'option_not_linked_to_menu: option % / menu %',
      new.option_id, new.menu_id
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

create trigger menu_options_validate
  before insert or update on public.menu_options
  for each row execute function public.validate_menu_option();
