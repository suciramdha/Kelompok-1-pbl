-- Bayar kasir khusus pickup di outlet.
-- File lokal ini belum diterapkan ke Supabase dev sampai pengguna menyetujui
-- tahap migrasi berikutnya.

alter table public.payments
  add column if not exists cash_tendered integer
    check (cash_tendered is null or cash_tendered >= 0),
  add column if not exists cash_change integer
    check (cash_change is null or cash_change >= 0);

alter table public.payments
  add constraint payments_cash_amounts_consistent
  check (
    (cash_tendered is null and cash_change is null)
    or (
      method = 'cash'
      and cash_tendered is not null
      and cash_change is not null
      and cash_tendered >= amount
      and cash_change = cash_tendered - amount
    )
  );

create unique index if not exists payments_one_paid_per_order_idx
  on public.payments (order_id)
  where status = 'paid';

create or replace function public.confirm_pickup_payment(
  p_order_id uuid,
  p_method public.payment_method,
  p_cash_tendered integer default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_order public.orders%rowtype;
  v_cash_change integer;
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  if not public.is_staff() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;

  if p_method is null or p_method not in ('qris', 'cash') then
    raise exception 'invalid_payment_method' using errcode = 'P0001';
  end if;

  select *
  into v_order
  from public.orders
  where id = p_order_id
  for update;

  if v_order.id is null then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  if v_order.fulfillment <> 'pickup' then
    raise exception 'pickup_only' using errcode = 'P0001';
  end if;

  if v_order.status = 'cancelled' then
    raise exception 'order_cancelled' using errcode = 'P0001';
  end if;

  if v_order.payment_status not in ('unpaid', 'waiting_confirmation') then
    raise exception 'payment_not_confirmable' using errcode = 'P0001';
  end if;

  if p_method = 'cash' then
    if p_cash_tendered is null then
      raise exception 'cash_tendered_required' using errcode = 'P0001';
    end if;
    if p_cash_tendered < v_order.total then
      raise exception 'cash_tendered_insufficient' using errcode = 'P0001';
    end if;
    v_cash_change := p_cash_tendered - v_order.total;
  elsif p_cash_tendered is not null then
    raise exception 'cash_tendered_not_allowed' using errcode = 'P0001';
  end if;

  insert into public.payments (
    order_id,
    method,
    status,
    amount,
    confirmed_by,
    confirmed_at,
    cash_tendered,
    cash_change
  )
  values (
    v_order.id,
    p_method,
    'paid',
    v_order.total,
    v_user,
    now(),
    case when p_method = 'cash' then p_cash_tendered end,
    v_cash_change
  );

  update public.orders
  set payment_status = 'paid',
      payment_method = p_method
  where id = p_order_id
    and fulfillment = 'pickup'
    and status <> 'cancelled'
    and payment_status in ('unpaid', 'waiting_confirmation');

  if not found then
    raise exception 'payment_not_confirmable' using errcode = 'P0001';
  end if;
end;
$$;

revoke all on function public.confirm_pickup_payment(
  uuid,
  public.payment_method,
  integer
) from public, anon, authenticated;
grant execute on function public.confirm_pickup_payment(
  uuid,
  public.payment_method,
  integer
) to authenticated;

-- Jalur lama tetap untuk delivery. Pickup harus lewat meja Bayar agar metode
-- akhir dan uang tunai/kembalian tercatat.
create or replace function public.confirm_payment(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_order public.orders%rowtype;
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  if not public.is_staff() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;

  select *
  into v_order
  from public.orders
  where id = p_order_id
  for update;

  if v_order.id is null then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  if v_order.fulfillment = 'pickup' then
    raise exception 'pickup_payment_requires_counter'
      using errcode = 'P0001';
  end if;

  if v_order.status = 'cancelled' then
    raise exception 'order_cancelled' using errcode = 'P0001';
  end if;

  if v_order.payment_status not in ('unpaid', 'waiting_confirmation') then
    raise exception 'payment_not_confirmable' using errcode = 'P0001';
  end if;

  insert into public.payments (
    order_id,
    method,
    status,
    amount,
    confirmed_by,
    confirmed_at
  )
  values (
    v_order.id,
    v_order.payment_method,
    'paid',
    v_order.total,
    v_user,
    now()
  );

  update public.orders
  set payment_status = 'paid'
  where id = p_order_id
    and payment_status in ('unpaid', 'waiting_confirmation');
end;
$$;

revoke all on function public.confirm_payment(uuid)
  from public, anon, authenticated;
grant execute on function public.confirm_payment(uuid) to authenticated;

-- Pickup boleh dimasak/siap ambil sebelum lunas, tetapi tidak boleh selesai.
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
      or (old.status = 'cooking' and new.status = 'ready' and old.fulfillment = 'pickup')
      or (old.status = 'ready' and new.status = 'completed')
      or (old.status = 'delivering' and new.status = 'completed')
    ) then
      raise exception 'invalid_order_transition: % -> %', old.status, new.status
        using errcode = 'P0001';
    end if;

    if old.fulfillment = 'pickup'
      and new.status = 'completed'
      and new.payment_status <> 'paid' then
      raise exception 'pickup_payment_required' using errcode = 'P0001';
    end if;
  end if;

  return new;
end;
$$;
