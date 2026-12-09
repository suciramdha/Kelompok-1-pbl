-- M1 — Tabel, kolom, constraint, dan index.
-- Bentuk final ada di docs/architecture/data-model.md §4–§7 dan §11.
-- RLS menyusul di migrasi berikutnya; jangan menambah policy di sini.

-- ---------------------------------------------------------------- identitas

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.user_role not null default 'user',
  full_name text,
  username extensions.citext unique,
  phone text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- katalog

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug extensions.citext not null unique,
  name text not null,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.menus (
  id uuid primary key default gen_random_uuid(),
  slug extensions.citext not null unique,
  name text not null,
  description text,
  category_id uuid not null references public.categories (id) on delete restrict,
  base_price integer not null check (base_price >= 0),
  compare_at_price integer check (compare_at_price is null or compare_at_price >= 0),
  image_url text,
  badge text,
  cook_time_minutes integer check (cook_time_minutes is null or cook_time_minutes >= 0),
  is_available boolean not null default true,
  is_featured boolean not null default false,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.option_groups (
  id uuid primary key default gen_random_uuid(),
  slug extensions.citext not null unique,
  name text not null,
  type public.option_group_type not null,
  is_required boolean not null default false,
  min_select integer not null default 0 check (min_select >= 0),
  max_select integer check (max_select is null or max_select > 0),
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  constraint option_groups_select_range check (
    max_select is null or min_select <= max_select
  )
);

create table public.options (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.option_groups (id) on delete cascade,
  slug extensions.citext not null,
  name text not null,
  description text,
  price_delta integer not null default 0,
  icon_key text,
  is_recommended boolean not null default false,
  max_qty integer not null default 1 check (max_qty > 0),
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (group_id, slug)
);

create table public.menu_option_groups (
  menu_id uuid not null references public.menus (id) on delete cascade,
  group_id uuid not null references public.option_groups (id) on delete cascade,
  sort_order integer not null default 0,
  is_required_override boolean,
  min_select_override integer check (min_select_override is null or min_select_override >= 0),
  max_select_override integer check (max_select_override is null or max_select_override > 0),
  created_at timestamptz not null default now(),
  primary key (menu_id, group_id)
);

create table public.menu_options (
  menu_id uuid not null references public.menus (id) on delete cascade,
  option_id uuid not null references public.options (id) on delete cascade,
  sort_order integer not null default 0,
  price_delta_override integer,
  created_at timestamptz not null default now(),
  primary key (menu_id, option_id)
);

create table public.outlets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address_line text,
  phone text,
  latitude numeric(9, 6),
  longitude numeric(9, 6),
  delivery_enabled boolean not null default false,
  delivery_fee_flat integer not null default 0 check (delivery_fee_flat >= 0),
  service_fee integer not null default 0 check (service_fee >= 0),
  free_delivery_min integer check (free_delivery_min is null or free_delivery_min >= 0),
  max_delivery_km numeric(4, 1) check (max_delivery_km is null or max_delivery_km > 0),
  qris_static_payload text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.favorites (
  user_id uuid not null references public.profiles (id) on delete cascade,
  menu_id uuid not null references public.menus (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, menu_id)
);

-- ---------------------------------------------------------------- alamat & keranjang

create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  label text not null,
  recipient_name text not null,
  phone text,
  address_line text not null,
  detail text,
  note text,
  latitude numeric(9, 6),
  longitude numeric(9, 6),
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.carts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  fulfillment public.fulfillment,
  payment_method public.payment_method,
  address_id uuid references public.addresses (id) on delete set null,
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.cart_items (
  id uuid primary key default gen_random_uuid(),
  cart_id uuid not null references public.carts (id) on delete cascade,
  menu_id uuid not null references public.menus (id) on delete cascade,
  quantity integer not null check (quantity > 0),
  note text,
  created_at timestamptz not null default now()
);

create table public.cart_item_options (
  cart_item_id uuid not null references public.cart_items (id) on delete cascade,
  option_id uuid not null references public.options (id) on delete cascade,
  quantity integer not null default 1 check (quantity > 0),
  created_at timestamptz not null default now(),
  primary key (cart_item_id, option_id)
);

-- ---------------------------------------------------------------- transaksi

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  user_id uuid not null references public.profiles (id) on delete restrict,
  outlet_id uuid not null references public.outlets (id) on delete restrict,
  status public.order_status not null default 'confirmed',
  payment_status public.payment_status not null default 'unpaid',
  payment_method public.payment_method not null,
  fulfillment public.fulfillment not null,
  note text,
  subtotal integer not null check (subtotal >= 0),
  delivery_fee integer not null default 0 check (delivery_fee >= 0),
  service_fee integer not null default 0 check (service_fee >= 0),
  total integer not null check (total >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.order_addresses (
  order_id uuid primary key references public.orders (id) on delete cascade,
  recipient_name text not null,
  phone text,
  address_line text not null,
  detail text,
  note text,
  latitude numeric(9, 6),
  longitude numeric(9, 6),
  created_at timestamptz not null default now()
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  menu_id uuid references public.menus (id) on delete set null,
  name_snapshot text not null,
  unit_price_snapshot integer not null check (unit_price_snapshot >= 0),
  quantity integer not null check (quantity > 0),
  note text,
  is_customize boolean not null default false,
  line_total integer not null check (line_total >= 0),
  created_at timestamptz not null default now()
);

create table public.order_item_options (
  id uuid primary key default gen_random_uuid(),
  order_item_id uuid not null references public.order_items (id) on delete cascade,
  group_label_snapshot text not null,
  option_label_snapshot text not null,
  price_delta_snapshot integer not null default 0,
  quantity integer not null default 1 check (quantity > 0),
  created_at timestamptz not null default now()
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  method public.payment_method not null,
  status public.payment_status not null default 'unpaid',
  amount integer not null check (amount >= 0),
  confirmed_by uuid references public.profiles (id) on delete set null,
  confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.order_status_history (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  from_status public.order_status,
  to_status public.order_status not null,
  changed_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

-- Counter harian untuk next_order_number(); tidak diekspos ke client.
create table public.order_number_counters (
  order_date date primary key,
  last_number integer not null default 0 check (last_number >= 0),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- index

create index orders_user_created_idx on public.orders (user_id, created_at desc);
create index orders_active_status_idx on public.orders (status)
  where status in ('confirmed', 'cooking', 'delivering');
create index order_items_order_idx on public.order_items (order_id);
create index order_item_options_item_idx on public.order_item_options (order_item_id);
create index cart_items_cart_idx on public.cart_items (cart_id);
create index cart_item_options_item_idx on public.cart_item_options (cart_item_id);
create index addresses_user_idx on public.addresses (user_id);
create unique index addresses_primary_per_user_idx on public.addresses (user_id)
  where is_primary;
create index menus_category_sort_idx on public.menus (category_id, sort_order);
create index menu_options_menu_idx on public.menu_options (menu_id);
