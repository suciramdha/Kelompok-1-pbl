-- Stok hybrid lokuak.
--
-- Status: BELUM diterapkan ke Supabase dev/production. File ini hanya
-- migrasi lokal; jangan menganggap kolom/tabel stok sudah ada di live.
--
-- Model:
--   * Seblak Prasmanan tidak punya stok porsi. Owner membiarkan
--     menus.track_stock mati untuk menu prasmanan; yang dilacak adalah
--     toppingnya.
--   * Topping adalah entitas stock_items tersendiri. Banyak baris options
--     (mis. Ceker di Topping Tambahan dan Ceker di grup prasmanan) dapat
--     menunjuk stock_items.id yang sama, sehingga stoknya benar-benar
--     bersama dan checkout tidak mencocokkan nama mentah.
--   * Menu paket tetap boleh memakai stok porsi opsional di menus.
--   * Level pedas/kuah/suhu tidak ditautkan ke stock_items oleh backfill.
--   * Menu/topping tanpa lacak stok selalu tersedia selama aktif.
--
-- Backfill di bawah membuat satu stock_items untuk tiap nama topping yang
-- sama (case-insensitive, trim) pada grup slug topping-*, lalu menautkan
-- opsi-opsi itu. Semua hasil backfill track_stock=false dan quantity=0,
-- jadi perilaku checkout tidak berubah sampai owner mengaktifkan lacak
-- stok dan mengisi jumlah dari halaman Stok. Ini perubahan tautan katalog
-- saat migrasi diterapkan; periksa halaman Stok sesudahnya.
--
-- Gerbang penerapan manual oleh pemilik akun Supabase:
--   1. Dashboard proyek dev > SQL Editor > query baru.
--   2. Tempel seluruh file ini dan Run satu kali.
--   3. Jalankan supabase/tests/hybrid_stock_test.sql utuh; script rollback.
--   4. Buka owner > Stok, periksa tautan topping bersama, aktifkan lacak
--      stok hanya untuk topping/menu porsi yang memang mau dilacak, isi
--      jumlah awal. Jangan aktifkan stok porsi Seblak Prasmanan.
--   5. Tes checkout dan pembatalan confirmed dengan akun tes.
-- Aplikasi baru punya fallback baca katalog/owner sebelum migrasi ini,
-- tetapi halaman Stok dan penyimpanan stok baru bekerja sesudah migrasi.

alter table public.menus
  add column if not exists track_stock boolean not null default false,
  add column if not exists stock_quantity integer not null default 0
    check (stock_quantity >= 0),
  add column if not exists stock_low_threshold integer not null default 5
    check (stock_low_threshold >= 0);

create table if not exists public.stock_items (
  id uuid primary key default gen_random_uuid(),
  name extensions.citext not null unique
    check (char_length(btrim(name::text)) > 0),
  track_stock boolean not null default false,
  quantity integer not null default 0 check (quantity >= 0),
  low_threshold integer not null default 5 check (low_threshold >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.options
  add column if not exists stock_item_id uuid
    references public.stock_items (id) on delete restrict;

create index if not exists options_stock_item_idx
  on public.options (stock_item_id)
  where stock_item_id is not null;

-- Snapshot reservasi per order. Satu baris agregat untuk tiap menu porsi
-- terlacak dan tiap stock_items topping terlacak. released_at adalah
-- penanda idempotensi pengembalian stok saat pembatalan.
create table if not exists public.order_stock_reservations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  menu_id uuid references public.menus (id) on delete set null,
  stock_item_id uuid references public.stock_items (id) on delete restrict,
  quantity integer not null check (quantity > 0),
  released_at timestamptz,
  created_at timestamptz not null default now(),
  constraint order_stock_reservations_one_target check (
    (menu_id is not null and stock_item_id is null)
    or (menu_id is null and stock_item_id is not null)
  )
);

create unique index if not exists order_stock_reservations_menu_uidx
  on public.order_stock_reservations (order_id, menu_id)
  where menu_id is not null;
create unique index if not exists order_stock_reservations_topping_uidx
  on public.order_stock_reservations (order_id, stock_item_id)
  where stock_item_id is not null;
create index if not exists order_stock_reservations_order_idx
  on public.order_stock_reservations (order_id)
  where released_at is null;

-- Backfill identitas topping bersama. Hanya grup topping-*; level pedas,
-- kuah, dan suhu sengaja tidak ikut.
insert into public.stock_items (name)
select min(o.name)
from public.options o
join public.option_groups og on og.id = o.group_id
where og.slug like 'topping-%'
group by lower(btrim(o.name))
on conflict (name) do nothing;

update public.options o
set stock_item_id = si.id
from public.option_groups og, public.stock_items si
where og.id = o.group_id
  and og.slug like 'topping-%'
  and o.stock_item_id is null
  and lower(btrim(si.name::text)) = lower(btrim(o.name));

create or replace function public.touch_stock_item_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists stock_items_touch_updated_at on public.stock_items;
create trigger stock_items_touch_updated_at
before update on public.stock_items
for each row execute function public.touch_stock_item_updated_at();

alter table public.stock_items enable row level security;
alter table public.order_stock_reservations enable row level security;

drop policy if exists stock_items_select_all on public.stock_items;
drop policy if exists stock_items_insert_owner on public.stock_items;
drop policy if exists stock_items_update_owner on public.stock_items;
drop policy if exists stock_items_delete_owner on public.stock_items;

-- Pelanggan perlu membaca sisa/habis topping. Tulis hanya owner; perubahan
-- jumlah harian dari aplikasi memakai RPC atomik di bawah.
create policy stock_items_select_all on public.stock_items
  for select to anon, authenticated using (true);
create policy stock_items_insert_owner on public.stock_items
  for insert to authenticated with check (public.is_owner());
create policy stock_items_update_owner on public.stock_items
  for update to authenticated
  using (public.is_owner()) with check (public.is_owner());
create policy stock_items_delete_owner on public.stock_items
  for delete to authenticated using (public.is_owner());

-- Reservasi tidak diekspos ke client. Hanya fungsi security definer dan
-- trigger pembatalan yang menyentuhnya.
revoke all on public.order_stock_reservations from public, anon, authenticated;
revoke all on public.stock_items from public, anon, authenticated;
grant select on public.stock_items to anon, authenticated;
grant insert (name, track_stock, quantity, low_threshold)
  on public.stock_items to authenticated;
-- quantity existing hanya berubah lewat RPC atomik owner/checkout/cancel.
grant update (name, track_stock, low_threshold)
  on public.stock_items to authenticated;
grant delete on public.stock_items to authenticated;


-- ---------------------------------------------------------------- reservasi

-- Mengunci menu terlacak menurut id, lalu stock_items menurut id. Urutan
-- global yang sama dipakai trigger pembatalan untuk menghindari deadlock
-- antar-checkout/pembatalan. Agregat dihitung dari output quote, tetapi
-- stok divalidasi ulang sesudah lock karena quote adalah stable.
create or replace function public.reserve_stock_for_order(p_items jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_reservations jsonb := '[]'::jsonb;
  v_row record;
begin
  -- Lock semua menu yang diminta lebih dulu, terurut id.
  perform m.id
  from public.menus m
  where m.id in (
    select distinct (item ->> 'menu_id')::uuid
    from jsonb_array_elements(p_items) item
  )
  order by m.id
  for update;

  -- Lalu lock semua topping bersama yang diminta, terurut id.
  perform si.id
  from public.stock_items si
  where si.id in (
    select distinct (opt ->> 'stock_item_id')::uuid
    from jsonb_array_elements(p_items) item
    cross join lateral jsonb_array_elements(
      coalesce(item -> 'options', '[]'::jsonb)
    ) opt
    where nullif(opt ->> 'stock_item_id', '') is not null
  )
  order by si.id
  for update;

  for v_row in
    select wanted.menu_id, wanted.quantity
    from (
      select (item ->> 'menu_id')::uuid as menu_id,
             sum((item ->> 'qty')::integer) as quantity
      from jsonb_array_elements(p_items) item
      group by 1
    ) wanted
    join public.menus m on m.id = wanted.menu_id
    where m.track_stock
    order by wanted.menu_id
  loop
    update public.menus
    set stock_quantity = stock_quantity - v_row.quantity
    where id = v_row.menu_id
      and track_stock
      and stock_quantity >= v_row.quantity;
    if not found then
      raise exception 'menu_stock_insufficient' using errcode = 'P0001';
    end if;
    v_reservations := v_reservations || jsonb_build_object(
      'menu_id', v_row.menu_id,
      'stock_item_id', null,
      'quantity', v_row.quantity
    );
  end loop;

  for v_row in
    select wanted.stock_item_id, wanted.quantity
    from (
      select (opt ->> 'stock_item_id')::uuid as stock_item_id,
             sum((item ->> 'qty')::integer * (opt ->> 'qty')::integer)
               as quantity
      from jsonb_array_elements(p_items) item
      cross join lateral jsonb_array_elements(
        coalesce(item -> 'options', '[]'::jsonb)
      ) opt
      where nullif(opt ->> 'stock_item_id', '') is not null
      group by 1
    ) wanted
    join public.stock_items si on si.id = wanted.stock_item_id
    where si.track_stock
    order by wanted.stock_item_id
  loop
    update public.stock_items
    set quantity = quantity - v_row.quantity
    where id = v_row.stock_item_id
      and track_stock
      and quantity >= v_row.quantity;
    if not found then
      raise exception 'topping_stock_insufficient' using errcode = 'P0001';
    end if;
    v_reservations := v_reservations || jsonb_build_object(
      'menu_id', null,
      'stock_item_id', v_row.stock_item_id,
      'quantity', v_row.quantity
    );
  end loop;

  return v_reservations;
end;
$$;

revoke all on function public.reserve_stock_for_order(jsonb)
  from public, anon, authenticated;

-- Pembatalan existing hanya sah dari confirmed (sebelum cooking) untuk
-- pelanggan maupun staf. Trigger ini mengembalikan stok tepat pada
-- transisi confirmed -> cancelled. Sesudah cooking tidak ada transisi
-- cancelled yang sah, jadi stok bahan yang sudah dimasak tidak kembali.
-- released_at membuat pengembalian idempoten.
create or replace function public.release_stock_on_order_cancel()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row record;
begin
  if old.status = 'confirmed' and new.status = 'cancelled' then
    perform m.id
    from public.menus m
    join public.order_stock_reservations r on r.menu_id = m.id
    where r.order_id = new.id and r.released_at is null
    order by m.id
    for update of m;

    perform si.id
    from public.stock_items si
    join public.order_stock_reservations r on r.stock_item_id = si.id
    where r.order_id = new.id and r.released_at is null
    order by si.id
    for update of si;

    for v_row in
      select id, menu_id, stock_item_id, quantity
      from public.order_stock_reservations
      where order_id = new.id and released_at is null
      order by menu_id nulls last, stock_item_id nulls last, id
      for update
    loop
      if v_row.menu_id is not null then
        update public.menus
        set stock_quantity = stock_quantity + v_row.quantity
        where id = v_row.menu_id;
      else
        update public.stock_items
        set quantity = quantity + v_row.quantity
        where id = v_row.stock_item_id;
      end if;
      update public.order_stock_reservations
      set released_at = now()
      where id = v_row.id and released_at is null;
    end loop;
  end if;
  return new;
end;
$$;

drop trigger if exists orders_release_stock_on_cancel on public.orders;
create trigger orders_release_stock_on_cancel
after update of status on public.orders
for each row execute function public.release_stock_on_order_cancel();

revoke all on function public.release_stock_on_order_cancel()
  from public, anon, authenticated;

-- ------------------------------------------------------------- RPC owner

create or replace function public.owner_adjust_menu_stock(
  p_menu_id uuid,
  p_delta integer
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_quantity integer;
begin
  if not public.is_owner() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;
  if p_delta is null or p_delta = 0 then
    raise exception 'invalid_stock_delta' using errcode = 'P0001';
  end if;
  update public.menus
  set stock_quantity = stock_quantity + p_delta
  where id = p_menu_id
    and track_stock
    and stock_quantity + p_delta >= 0
  returning stock_quantity into v_quantity;
  if v_quantity is null then
    raise exception 'stock_not_adjustable' using errcode = 'P0001';
  end if;
  return v_quantity;
end;
$$;

create or replace function public.owner_adjust_topping_stock(
  p_stock_item_id uuid,
  p_delta integer
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_quantity integer;
begin
  if not public.is_owner() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;
  if p_delta is null or p_delta = 0 then
    raise exception 'invalid_stock_delta' using errcode = 'P0001';
  end if;
  update public.stock_items
  set quantity = quantity + p_delta
  where id = p_stock_item_id
    and track_stock
    and quantity + p_delta >= 0
  returning quantity into v_quantity;
  if v_quantity is null then
    raise exception 'stock_not_adjustable' using errcode = 'P0001';
  end if;
  return v_quantity;
end;
$$;

create or replace function public.owner_set_menu_stock(
  p_menu_id uuid,
  p_track_stock boolean,
  p_quantity integer,
  p_low_threshold integer,
  p_expected_quantity integer default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_owner() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;
  if p_track_stock is null or p_quantity is null or p_quantity < 0
     or p_low_threshold is null or p_low_threshold < 0 then
    raise exception 'invalid_stock' using errcode = 'P0001';
  end if;
  update public.menus
  set track_stock = p_track_stock,
      stock_quantity = p_quantity,
      stock_low_threshold = p_low_threshold
  where id = p_menu_id
    and (p_expected_quantity is null
         or stock_quantity = p_expected_quantity);
  if not found then
    if exists (select 1 from public.menus where id = p_menu_id) then
      raise exception 'stock_changed' using errcode = 'P0001';
    end if;
    raise exception 'menu_not_found' using errcode = 'P0001';
  end if;
end;
$$;

create or replace function public.owner_set_topping_stock(
  p_stock_item_id uuid,
  p_name text,
  p_track_stock boolean,
  p_quantity integer,
  p_low_threshold integer,
  p_expected_quantity integer default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_owner() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;
  if nullif(btrim(coalesce(p_name, '')), '') is null
     or p_track_stock is null or p_quantity is null or p_quantity < 0
     or p_low_threshold is null or p_low_threshold < 0 then
    raise exception 'invalid_stock' using errcode = 'P0001';
  end if;
  update public.stock_items
  set name = btrim(p_name),
      track_stock = p_track_stock,
      quantity = p_quantity,
      low_threshold = p_low_threshold
  where id = p_stock_item_id
    and (p_expected_quantity is null or quantity = p_expected_quantity);
  if not found then
    if exists (select 1 from public.stock_items where id = p_stock_item_id) then
      raise exception 'stock_changed' using errcode = 'P0001';
    end if;
    raise exception 'stock_item_not_found' using errcode = 'P0001';
  end if;
end;
$$;

revoke all on function public.owner_adjust_menu_stock(uuid, integer)
  from public, anon, authenticated;
revoke all on function public.owner_adjust_topping_stock(uuid, integer)
  from public, anon, authenticated;
revoke all on function public.owner_set_menu_stock(uuid, boolean, integer, integer, integer)
  from public, anon, authenticated;
revoke all on function public.owner_set_topping_stock(uuid, text, boolean, integer, integer, integer)
  from public, anon, authenticated;
grant execute on function public.owner_adjust_menu_stock(uuid, integer)
  to authenticated;
grant execute on function public.owner_adjust_topping_stock(uuid, integer)
  to authenticated;
grant execute on function public.owner_set_menu_stock(uuid, boolean, integer, integer, integer)
  to authenticated;
grant execute on function public.owner_set_topping_stock(uuid, text, boolean, integer, integer, integer)
  to authenticated;

-- ------------------------------------------------- quote & checkout baru

create or replace function public.checkout_quote_internal(
  p_user_id uuid,
  p_items jsonb,
  p_fulfillment public.fulfillment,
  p_address_id uuid
)
returns table (
  quote_outlet public.outlets,
  quote_address public.addresses,
  quote_items jsonb,
  quote_subtotal integer,
  quote_delivery_fee integer,
  quote_service_fee integer,
  quote_total integer,
  quote_distance_km double precision
)
language plpgsql
stable
security invoker
set search_path = public
as $$
declare
  v_outlet public.outlets%rowtype;
  v_address public.addresses%rowtype;
  v_item jsonb;
  v_opt jsonb;
  v_opts jsonb;
  v_menu public.menus%rowtype;
  v_menu_id uuid;
  v_qty integer;
  v_unit integer;
  v_line integer;
  v_opt_id uuid;
  v_opt_qty integer;
  v_opt_delta integer;
  v_opt_name text;
  v_group_label text;
  v_stock_item_id uuid;
  v_opts_out jsonb;
  v_items_out jsonb := '[]'::jsonb;
  v_subtotal integer := 0;
  v_delivery_fee integer := 0;
  v_service_fee integer := 0;
  v_total integer;
  v_distance double precision;
  v_item_count integer := 0;
begin
  if p_user_id is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  if p_fulfillment is null then
    raise exception 'fulfillment_required' using errcode = 'P0001';
  end if;

  if p_items is null
     or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'cart_empty' using errcode = 'P0001';
  end if;

  select * into v_outlet
  from public.outlets
  where is_active
  order by created_at
  limit 1;

  if v_outlet.id is null then
    raise exception 'outlet_not_configured' using errcode = 'P0001';
  end if;

  -- Gerbang jam outlet untuk preview_checkout dan create_order sekaligus.
  -- Pesanan lama tidak melewati fungsi ini, jadi status/pembayaran kasir
  -- tetap bisa diproses setelah outlet tutup.
  if not public.outlet_is_open_at(v_outlet, now()) then
    raise exception 'outlet_closed' using errcode = 'P0001';
  end if;

  if p_fulfillment = 'delivery' and not v_outlet.delivery_enabled then
    raise exception 'delivery_disabled' using errcode = 'P0001';
  end if;

  if p_address_id is not null then
    select * into v_address
    from public.addresses
    where id = p_address_id and user_id = p_user_id;

    if v_address.id is null then
      raise exception 'address_not_found' using errcode = 'P0001';
    end if;
  elsif p_fulfillment = 'delivery' then
    raise exception 'address_required' using errcode = 'P0001';
  end if;

  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_menu_id := nullif(v_item ->> 'menu_id', '')::uuid;
    v_qty := coalesce((v_item ->> 'quantity')::integer, 0);

    if v_menu_id is null then
      raise exception 'menu_not_found' using errcode = 'P0001';
    end if;
    if v_qty <= 0 then
      raise exception 'invalid_quantity' using errcode = 'P0001';
    end if;

    select * into v_menu from public.menus where id = v_menu_id;
    if v_menu.id is null then
      raise exception 'menu_not_found' using errcode = 'P0001';
    end if;
    if not v_menu.is_available then
      raise exception 'menu_unavailable' using errcode = 'P0001';
    end if;

    if v_item ? 'options' and jsonb_typeof(v_item -> 'options') = 'array' then
      v_opts := v_item -> 'options';
    else
      v_opts := '[]'::jsonb;
    end if;

    v_unit := public.menu_unit_price(v_menu_id, v_opts);
    v_line := v_unit * v_qty;
    v_opts_out := '[]'::jsonb;

    for v_opt in select value from jsonb_array_elements(v_opts)
    loop
      v_opt_id := nullif(v_opt ->> 'option_id', '')::uuid;
      v_opt_qty := coalesce(
        (v_opt ->> 'quantity')::integer,
        (v_opt ->> 'qty')::integer,
        1
      );

      select o.name,
             og.name,
             coalesce(mo.price_delta_override, o.price_delta),
             o.stock_item_id
        into v_opt_name, v_group_label, v_opt_delta, v_stock_item_id
      from public.menu_options mo
      join public.options o on o.id = mo.option_id
      join public.option_groups og on og.id = o.group_id
      where mo.menu_id = v_menu_id and mo.option_id = v_opt_id;

      v_opts_out := v_opts_out || jsonb_build_object(
        'option_id', v_opt_id,
        'stock_item_id', v_stock_item_id,
        'group_label', v_group_label,
        'option_label', v_opt_name,
        'delta', v_opt_delta,
        'qty', v_opt_qty
      );
    end loop;

    v_subtotal := v_subtotal + v_line;
    v_item_count := v_item_count + 1;

    v_items_out := v_items_out || jsonb_build_object(
      'menu_id', v_menu_id,
      'name', v_menu.name,
      'unit', v_unit,
      'qty', v_qty,
      'note', v_item ->> 'note',
      'is_customize', jsonb_array_length(v_opts_out) > 0,
      'line_total', v_line,
      'options', v_opts_out
    );
  end loop;

  if v_item_count = 0 then
    raise exception 'cart_empty' using errcode = 'P0001';
  end if;

  -- Stok divalidasi dari agregat seluruh baris. Menu yang sama dan topping
  -- bersama yang muncul di beberapa baris/opsi tidak boleh lolos hanya
  -- karena tiap baris sendiri terlihat cukup. Fungsi quote tetap stable;
  -- penguncian dan pengurangan atomik dilakukan reserve_stock_for_order().
  if exists (
    select 1
    from (
      select (item ->> 'menu_id')::uuid as menu_id,
             sum((item ->> 'qty')::integer) as quantity
      from jsonb_array_elements(v_items_out) item
      group by 1
    ) wanted
    join public.menus m on m.id = wanted.menu_id
    where m.track_stock and wanted.quantity > m.stock_quantity
  ) then
    raise exception 'menu_stock_insufficient' using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from (
      select (opt ->> 'stock_item_id')::uuid as stock_item_id,
             sum((item ->> 'qty')::integer * (opt ->> 'qty')::integer)
               as quantity
      from jsonb_array_elements(v_items_out) item
      cross join lateral jsonb_array_elements(
        coalesce(item -> 'options', '[]'::jsonb)
      ) opt
      where nullif(opt ->> 'stock_item_id', '') is not null
      group by 1
    ) wanted
    join public.stock_items si on si.id = wanted.stock_item_id
    where si.track_stock and wanted.quantity > si.quantity
  ) then
    raise exception 'topping_stock_insufficient' using errcode = 'P0001';
  end if;

  if p_fulfillment = 'delivery' then
    if v_outlet.latitude is null or v_outlet.longitude is null
       or v_address.latitude is null or v_address.longitude is null then
      raise exception 'location_missing' using errcode = 'P0001';
    end if;

    v_distance := 6371 * 2 * asin(sqrt(
      power(sin(radians((v_address.latitude - v_outlet.latitude) / 2)), 2)
      + cos(radians(v_outlet.latitude))
        * cos(radians(v_address.latitude))
        * power(sin(radians((v_address.longitude - v_outlet.longitude) / 2)), 2)
    ));

    if v_outlet.max_delivery_km is not null
       and v_distance > v_outlet.max_delivery_km then
      raise exception 'delivery_out_of_range' using errcode = 'P0001';
    end if;

    if v_outlet.free_delivery_min is not null
       and v_subtotal >= v_outlet.free_delivery_min then
      v_delivery_fee := 0;
    else
      v_delivery_fee := v_outlet.delivery_fee_flat;
    end if;
  end if;

  v_service_fee := v_outlet.service_fee;
  v_total := v_subtotal + v_delivery_fee + v_service_fee;

  quote_outlet := v_outlet;
  quote_address := v_address;
  quote_items := v_items_out;
  quote_subtotal := v_subtotal;
  quote_delivery_fee := v_delivery_fee;
  quote_service_fee := v_service_fee;
  quote_total := v_total;
  quote_distance_km := v_distance;
  return next;
  return;
end;
$$;

revoke all on function public.checkout_quote_internal(uuid, jsonb, public.fulfillment, uuid)
  from public, anon, authenticated;

create or replace function public.create_order(
  p_items jsonb,
  p_fulfillment public.fulfillment,
  p_payment_method public.payment_method,
  p_address_id uuid default null,
  p_note text default null
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_quote record;
  v_outlet public.outlets%rowtype;
  v_address public.addresses%rowtype;
  v_item jsonb;
  v_opt jsonb;
  v_items_out jsonb;
  v_subtotal integer;
  v_delivery_fee integer;
  v_service_fee integer;
  v_total integer;
  v_order_id uuid;
  v_order_number text;
  v_item_id uuid;
  v_reservations jsonb;
  v_reservation jsonb;
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  if p_fulfillment is null then
    raise exception 'fulfillment_required' using errcode = 'P0001';
  end if;

  if p_payment_method is null then
    raise exception 'payment_method_required' using errcode = 'P0001';
  end if;

  -- Satu record: rowtype outlet/address tidak boleh ikut daftar INTO
  -- banyak item di plpgsql.
  select * into v_quote
  from public.checkout_quote_internal(
         v_user, p_items, p_fulfillment, p_address_id
       ) q;

  v_outlet := v_quote.quote_outlet;
  v_address := v_quote.quote_address;
  v_items_out := v_quote.quote_items;
  v_subtotal := v_quote.quote_subtotal;
  v_delivery_fee := v_quote.quote_delivery_fee;
  v_service_fee := v_quote.quote_service_fee;
  v_total := v_quote.quote_total;

  -- Kurangi stok di transaksi yang sama sebelum order dibuat. Bila insert
  -- order/item/pembayaran sesudah ini gagal, seluruh transaksi rollback
  -- termasuk pengurangan stok.
  v_reservations := public.reserve_stock_for_order(v_items_out);

  v_order_number := public.next_order_number();

  insert into public.orders (
    order_number, user_id, outlet_id, status, payment_status,
    payment_method, fulfillment, note,
    subtotal, delivery_fee, service_fee, total
  )
  values (
    v_order_number, v_user, v_outlet.id, 'confirmed', 'unpaid',
    p_payment_method, p_fulfillment, p_note,
    v_subtotal, v_delivery_fee, v_service_fee, v_total
  )
  returning id into v_order_id;

  if v_address.id is not null then
    insert into public.order_addresses (
      order_id, recipient_name, phone, address_line, detail, note,
      latitude, longitude
    )
    values (
      v_order_id, v_address.recipient_name, v_address.phone,
      v_address.address_line, v_address.detail, v_address.note,
      v_address.latitude, v_address.longitude
    );
  end if;

  for v_item in select value from jsonb_array_elements(v_items_out)
  loop
    insert into public.order_items (
      order_id, menu_id, name_snapshot, unit_price_snapshot,
      quantity, note, is_customize, line_total
    )
    values (
      v_order_id,
      (v_item ->> 'menu_id')::uuid,
      v_item ->> 'name',
      (v_item ->> 'unit')::integer,
      (v_item ->> 'qty')::integer,
      v_item ->> 'note',
      (v_item ->> 'is_customize')::boolean,
      (v_item ->> 'line_total')::integer
    )
    returning id into v_item_id;

    for v_opt in select value from jsonb_array_elements(coalesce(v_item -> 'options', '[]'::jsonb))
    loop
      insert into public.order_item_options (
        order_item_id, group_label_snapshot, option_label_snapshot,
        price_delta_snapshot, quantity
      )
      values (
        v_item_id,
        v_opt ->> 'group_label',
        v_opt ->> 'option_label',
        (v_opt ->> 'delta')::integer,
        (v_opt ->> 'qty')::integer
      );
    end loop;
  end loop;

  for v_reservation in
    select value from jsonb_array_elements(v_reservations)
  loop
    insert into public.order_stock_reservations (
      order_id, menu_id, stock_item_id, quantity
    )
    values (
      v_order_id,
      nullif(v_reservation ->> 'menu_id', '')::uuid,
      nullif(v_reservation ->> 'stock_item_id', '')::uuid,
      (v_reservation ->> 'quantity')::integer
    );
  end loop;

  insert into public.payments (order_id, method, status, amount)
  values (v_order_id, p_payment_method, 'unpaid', v_total);

  delete from public.cart_items
  where cart_id in (select id from public.carts where user_id = v_user);

  update public.carts
  set fulfillment = null,
      payment_method = null,
      address_id = null,
      note = null
  where user_id = v_user;

  return v_order_number;
end;
$$;

revoke all on function public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text)
  from public, anon, authenticated;
grant execute on function public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text)
  to authenticated;
