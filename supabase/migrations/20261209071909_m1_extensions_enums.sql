-- M1 — Fondasi skema: extension dan enum.
-- Bentuk final ada di docs/architecture/data-model.md §1 dan §3.

create extension if not exists citext with schema extensions;
create extension if not exists pgcrypto with schema extensions;

-- Role aplikasi. Bukan role Postgres; dibaca lewat profiles.role.
create type public.user_role as enum ('user', 'kasir', 'owner');

-- Grup opsi: pilih satu atau pilih banyak.
create type public.option_group_type as enum ('single', 'multi');

-- Pilot hanya pickup, delivery disiapkan untuk diaktifkan tanpa migrasi baru.
create type public.fulfillment as enum ('delivery', 'pickup');

create type public.order_status as enum (
  'confirmed',
  'cooking',
  'delivering',
  'completed',
  'cancelled'
);

create type public.payment_status as enum (
  'unpaid',
  'waiting_confirmation',
  'paid',
  'refunded'
);

create type public.payment_method as enum ('qris', 'cash');
