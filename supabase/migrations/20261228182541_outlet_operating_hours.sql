-- Jam operasional outlet: buka setiap hari, default 10.00-22.00 WIB.
--
-- is_active tetap penanda outlet aktif di sistem dan tidak dipakai sebagai
-- buka/tutup. Status dihitung dari waktu server pada zona Asia/Jakarta.
-- Jam tutup lebih kecil dari jam buka berarti melewati tengah malam.
-- Jam buka sama dengan jam tutup berarti buka 24 jam. Tutup sementara
-- selalu menang atas jadwal.

alter table public.outlets
  add column if not exists opening_time time not null default time '10:00',
  add column if not exists closing_time time not null default time '22:00',
  add column if not exists temporarily_closed boolean not null default false,
  add column if not exists timezone text not null default 'Asia/Jakarta';

alter table public.outlets
  drop constraint if exists outlets_timezone_supported;

alter table public.outlets
  add constraint outlets_timezone_supported
  check (timezone = 'Asia/Jakarta');

comment on column public.outlets.opening_time is
  'Jam buka harian outlet pada timezone outlet.';
comment on column public.outlets.closing_time is
  'Jam tutup harian outlet; lebih kecil dari opening_time berarti lewat tengah malam, sama berarti 24 jam.';
comment on column public.outlets.temporarily_closed is
  'Tutup sementara oleh owner; menolak pesanan baru tanpa mengganggu pesanan lama.';
comment on column public.outlets.timezone is
  'Zona waktu jadwal outlet; saat ini hanya Asia/Jakarta.';

create or replace function public.outlet_is_open_at(
  p_outlet public.outlets,
  p_at timestamptz
)
returns boolean
language sql
stable
set search_path = public
as $$
  select case
    when p_outlet.id is null or p_at is null then false
    when p_outlet.temporarily_closed then false
    when p_outlet.opening_time = p_outlet.closing_time then true
    when p_outlet.opening_time < p_outlet.closing_time then
      (p_at at time zone p_outlet.timezone)::time >= p_outlet.opening_time
      and (p_at at time zone p_outlet.timezone)::time < p_outlet.closing_time
    else
      (p_at at time zone p_outlet.timezone)::time >= p_outlet.opening_time
      or (p_at at time zone p_outlet.timezone)::time < p_outlet.closing_time
  end;
$$;

revoke all on function public.outlet_is_open_at(public.outlets, timestamptz)
  from public, anon, authenticated;

create or replace function public.outlet_status(
  p_at timestamptz default now()
)
returns table (
  outlet_id uuid,
  is_open boolean,
  temporarily_closed boolean,
  opening_time time,
  closing_time time,
  timezone text,
  server_now timestamptz,
  next_change_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_outlet public.outlets%rowtype;
  v_local timestamp;
  v_local_date date;
  v_is_open boolean;
  v_next_local timestamp;
begin
  select *
    into v_outlet
  from public.outlets
  where is_active
  order by created_at
  limit 1;

  if v_outlet.id is null then
    raise exception 'outlet_not_configured' using errcode = 'P0001';
  end if;

  v_local := p_at at time zone v_outlet.timezone;
  v_local_date := v_local::date;
  v_is_open := public.outlet_is_open_at(v_outlet, p_at);

  if not v_outlet.temporarily_closed
     and v_outlet.opening_time <> v_outlet.closing_time then
    if v_is_open then
      if v_outlet.opening_time < v_outlet.closing_time then
        v_next_local := v_local_date + v_outlet.closing_time;
      elsif v_local::time >= v_outlet.opening_time then
        v_next_local := (v_local_date + 1) + v_outlet.closing_time;
      else
        v_next_local := v_local_date + v_outlet.closing_time;
      end if;
    else
      if v_local::time < v_outlet.opening_time then
        v_next_local := v_local_date + v_outlet.opening_time;
      else
        v_next_local := (v_local_date + 1) + v_outlet.opening_time;
      end if;
    end if;
  end if;

  outlet_id := v_outlet.id;
  is_open := v_is_open;
  temporarily_closed := v_outlet.temporarily_closed;
  opening_time := v_outlet.opening_time;
  closing_time := v_outlet.closing_time;
  timezone := v_outlet.timezone;
  server_now := p_at;
  next_change_at := case
    when v_next_local is null then null
    else v_next_local at time zone v_outlet.timezone
  end;
  return next;
  return;
end;
$$;

revoke all on function public.outlet_status(timestamptz)
  from public, anon, authenticated;
grant execute on function public.outlet_status(timestamptz)
  to anon, authenticated;

-- Definisi ulang checkout_quote_internal dari migrasi delivery, hanya
-- ditambah gerbang outlet_closed setelah outlet aktif ditemukan. Fungsi ini
-- dipakai preview_checkout dan create_order, jadi keduanya konsisten.
-- Internal, bukan RPC klien: pemanggilnya fungsi security definer di bawah,
-- dan p_user_id selalu berasal dari auth.uid() pemanggil itu.
