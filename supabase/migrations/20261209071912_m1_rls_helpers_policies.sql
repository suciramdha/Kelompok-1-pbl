-- M1 — RLS dan helper role.
-- Matriks akses ada di docs/architecture/data-model.md §8.
-- Prinsip: RLS aktif di semua tabel; tanpa policy = akses ditolak.

-- ---------------------------------------------------------------- helper role

-- security definer agar policy tidak rekursif ke profiles (dan tidak
-- bergantung pada RLS tabel profiles).
create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role in ('kasir', 'owner')
  );
$$;

create or replace function public.is_owner()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role = 'owner'
  );
$$;

-- ---------------------------------------------------------------- aktifkan RLS

alter table public.profiles enable row level security;
alter table public.favorites enable row level security;
alter table public.categories enable row level security;
alter table public.menus enable row level security;
alter table public.option_groups enable row level security;
alter table public.options enable row level security;
alter table public.menu_option_groups enable row level security;
alter table public.menu_options enable row level security;
alter table public.outlets enable row level security;
alter table public.addresses enable row level security;
alter table public.carts enable row level security;
alter table public.cart_items enable row level security;
alter table public.cart_item_options enable row level security;
alter table public.orders enable row level security;
alter table public.order_addresses enable row level security;
alter table public.order_items enable row level security;
alter table public.order_item_options enable row level security;
alter table public.payments enable row level security;
alter table public.order_status_history enable row level security;
alter table public.order_number_counters enable row level security;

-- ---------------------------------------------------------------- profiles

create policy profiles_select_own on public.profiles
  for select to authenticated
  using (id = auth.uid());

create policy profiles_select_staff on public.profiles
  for select to authenticated
  using (public.is_staff());

create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

create policy profiles_insert_owner on public.profiles
  for insert to authenticated
  with check (public.is_owner());

create policy profiles_update_owner on public.profiles
  for update to authenticated
  using (public.is_owner())
  with check (public.is_owner());

create policy profiles_delete_owner on public.profiles
  for delete to authenticated
  using (public.is_owner());

-- ---------------------------------------------------------------- favorites

create policy favorites_select_own on public.favorites
  for select to authenticated
  using (user_id = auth.uid());

create policy favorites_insert_own on public.favorites
  for insert to authenticated
  with check (user_id = auth.uid());

create policy favorites_delete_own on public.favorites
  for delete to authenticated
  using (user_id = auth.uid());

-- ---------------------------------------------------------------- katalog (baca publik)

create policy categories_select_all on public.categories
  for select to anon, authenticated
  using (true);

create policy menus_select_all on public.menus
  for select to anon, authenticated
  using (true);

create policy option_groups_select_all on public.option_groups
  for select to anon, authenticated
  using (true);

create policy options_select_all on public.options
  for select to anon, authenticated
  using (true);

create policy menu_option_groups_select_all on public.menu_option_groups
  for select to anon, authenticated
  using (true);

create policy menu_options_select_all on public.menu_options
  for select to anon, authenticated
  using (true);

create policy outlets_select_all on public.outlets
  for select to anon, authenticated
  using (true);

-- ---------------------------------------------------------------- katalog (tulis owner)

create policy categories_insert_owner on public.categories
  for insert to authenticated with check (public.is_owner());
create policy categories_update_owner on public.categories
  for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy categories_delete_owner on public.categories
  for delete to authenticated using (public.is_owner());

create policy menus_insert_owner on public.menus
  for insert to authenticated with check (public.is_owner());
create policy menus_update_owner on public.menus
  for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy menus_delete_owner on public.menus
  for delete to authenticated using (public.is_owner());

create policy option_groups_insert_owner on public.option_groups
  for insert to authenticated with check (public.is_owner());
create policy option_groups_update_owner on public.option_groups
  for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy option_groups_delete_owner on public.option_groups
  for delete to authenticated using (public.is_owner());

create policy options_insert_owner on public.options
  for insert to authenticated with check (public.is_owner());
create policy options_update_owner on public.options
  for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy options_delete_owner on public.options
  for delete to authenticated using (public.is_owner());

create policy menu_option_groups_insert_owner on public.menu_option_groups
  for insert to authenticated with check (public.is_owner());
create policy menu_option_groups_update_owner on public.menu_option_groups
  for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy menu_option_groups_delete_owner on public.menu_option_groups
  for delete to authenticated using (public.is_owner());

create policy menu_options_insert_owner on public.menu_options
  for insert to authenticated with check (public.is_owner());
create policy menu_options_update_owner on public.menu_options
  for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy menu_options_delete_owner on public.menu_options
  for delete to authenticated using (public.is_owner());

create policy outlets_update_owner on public.outlets
  for update to authenticated using (public.is_owner()) with check (public.is_owner());

-- ---------------------------------------------------------------- alamat

create policy addresses_select_own on public.addresses
  for select to authenticated using (user_id = auth.uid());
create policy addresses_insert_own on public.addresses
  for insert to authenticated with check (user_id = auth.uid());
create policy addresses_update_own on public.addresses
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
create policy addresses_delete_own on public.addresses
  for delete to authenticated using (user_id = auth.uid());

-- ---------------------------------------------------------------- keranjang

create policy carts_select_own on public.carts
  for select to authenticated using (user_id = auth.uid());
create policy carts_insert_own on public.carts
  for insert to authenticated with check (user_id = auth.uid());
create policy carts_update_own on public.carts
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());
create policy carts_delete_own on public.carts
  for delete to authenticated using (user_id = auth.uid());

create policy cart_items_select_own on public.cart_items
  for select to authenticated
  using (exists (
    select 1 from public.carts c
    where c.id = cart_items.cart_id and c.user_id = auth.uid()
  ));
create policy cart_items_insert_own on public.cart_items
  for insert to authenticated
  with check (exists (
    select 1 from public.carts c
    where c.id = cart_items.cart_id and c.user_id = auth.uid()
  ));
create policy cart_items_update_own on public.cart_items
  for update to authenticated
  using (exists (
    select 1 from public.carts c
    where c.id = cart_items.cart_id and c.user_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.carts c
    where c.id = cart_items.cart_id and c.user_id = auth.uid()
  ));
create policy cart_items_delete_own on public.cart_items
  for delete to authenticated
  using (exists (
    select 1 from public.carts c
    where c.id = cart_items.cart_id and c.user_id = auth.uid()
  ));

create policy cart_item_options_select_own on public.cart_item_options
  for select to authenticated
  using (exists (
    select 1
    from public.cart_items ci
    join public.carts c on c.id = ci.cart_id
    where ci.id = cart_item_options.cart_item_id and c.user_id = auth.uid()
  ));
create policy cart_item_options_insert_own on public.cart_item_options
  for insert to authenticated
  with check (exists (
    select 1
    from public.cart_items ci
    join public.carts c on c.id = ci.cart_id
    where ci.id = cart_item_options.cart_item_id and c.user_id = auth.uid()
  ));
create policy cart_item_options_update_own on public.cart_item_options
  for update to authenticated
  using (exists (
    select 1
    from public.cart_items ci
    join public.carts c on c.id = ci.cart_id
    where ci.id = cart_item_options.cart_item_id and c.user_id = auth.uid()
  ))
  with check (exists (
    select 1
    from public.cart_items ci
    join public.carts c on c.id = ci.cart_id
    where ci.id = cart_item_options.cart_item_id and c.user_id = auth.uid()
  ));
create policy cart_item_options_delete_own on public.cart_item_options
  for delete to authenticated
  using (exists (
    select 1
    from public.cart_items ci
    join public.carts c on c.id = ci.cart_id
    where ci.id = cart_item_options.cart_item_id and c.user_id = auth.uid()
  ));

-- ---------------------------------------------------------------- orders

create policy orders_select_own on public.orders
  for select to authenticated using (user_id = auth.uid());
create policy orders_select_staff on public.orders
  for select to authenticated using (public.is_staff());

-- Tidak ada insert/delete. Update status oleh staf; trigger
-- guard_order_money mengunci kolom uang untuk non-owner.
create policy orders_update_staff on public.orders
  for update to authenticated
  using (public.is_staff())
  with check (public.is_staff());

-- ---------------------------------------------------------------- detail order

create policy order_addresses_select_own on public.order_addresses
  for select to authenticated
  using (exists (
    select 1 from public.orders o
    where o.id = order_addresses.order_id and o.user_id = auth.uid()
  ));
create policy order_addresses_select_staff on public.order_addresses
  for select to authenticated using (public.is_staff());

create policy order_items_select_own on public.order_items
  for select to authenticated
  using (exists (
    select 1 from public.orders o
    where o.id = order_items.order_id and o.user_id = auth.uid()
  ));
create policy order_items_select_staff on public.order_items
  for select to authenticated using (public.is_staff());

create policy order_item_options_select_own on public.order_item_options
  for select to authenticated
  using (exists (
    select 1
    from public.order_items oi
    join public.orders o on o.id = oi.order_id
    where oi.id = order_item_options.order_item_id and o.user_id = auth.uid()
  ));
create policy order_item_options_select_staff on public.order_item_options
  for select to authenticated using (public.is_staff());

-- ---------------------------------------------------------------- pembayaran & history

create policy payments_select_own on public.payments
  for select to authenticated
  using (exists (
    select 1 from public.orders o
    where o.id = payments.order_id and o.user_id = auth.uid()
  ));
create policy payments_select_staff on public.payments
  for select to authenticated using (public.is_staff());
create policy payments_insert_staff on public.payments
  for insert to authenticated with check (public.is_staff());
create policy payments_update_staff on public.payments
  for update to authenticated
  using (public.is_staff())
  with check (public.is_staff());

create policy order_status_history_select_own on public.order_status_history
  for select to authenticated
  using (exists (
    select 1 from public.orders o
    where o.id = order_status_history.order_id and o.user_id = auth.uid()
  ));
create policy order_status_history_select_staff on public.order_status_history
  for select to authenticated using (public.is_staff());

-- order_number_counters: RLS aktif tanpa policy; hanya next_order_number()
-- (security definer) yang menyentuhnya.

-- ---------------------------------------------------------------- grant

-- anon hanya membaca katalog. Cabut privilege default Supabase dari anon agar
-- akses ke data transaksi gagal di level privilege (permission denied), bukan
-- sekadar menghasilkan 0 baris karena RLS.
revoke all on all tables in schema public from anon;

grant select on public.categories, public.menus, public.option_groups,
  public.options, public.menu_option_groups, public.menu_options, public.outlets
  to anon, authenticated;
