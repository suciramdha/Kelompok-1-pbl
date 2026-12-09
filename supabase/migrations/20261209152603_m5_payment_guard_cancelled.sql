-- M5 — RPC pembayaran menolak pesanan yang sudah dibatalkan.
-- Melengkapi 20261209151355_m5_payment_realtime: status pembayaran pesanan
-- cancelled tidak boleh berubah lagi oleh kedua RPC.

create or replace function public.mark_payment_claimed(p_order_id uuid)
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

  select * into v_order
  from public.orders
  where id = p_order_id and user_id = v_user
  for update;

  if v_order.id is null then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  if v_order.status = 'cancelled' then
    raise exception 'order_cancelled' using errcode = 'P0001';
  end if;

  if v_order.payment_status <> 'unpaid' then
    raise exception 'payment_not_unpaid' using errcode = 'P0001';
  end if;

  update public.orders
  set payment_status = 'waiting_confirmation'
  where id = p_order_id and payment_status = 'unpaid';
end;
$$;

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

  select * into v_order
  from public.orders
  where id = p_order_id
  for update;

  if v_order.id is null then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  if v_order.status = 'cancelled' then
    raise exception 'order_cancelled' using errcode = 'P0001';
  end if;

  if v_order.payment_status not in ('unpaid', 'waiting_confirmation') then
    raise exception 'payment_not_confirmable' using errcode = 'P0001';
  end if;

  insert into public.payments (order_id, method, status, amount, confirmed_by, confirmed_at)
  values (v_order.id, v_order.payment_method, 'paid', v_order.total, v_user, now());

  update public.orders
  set payment_status = 'paid'
  where id = p_order_id
    and payment_status in ('unpaid', 'waiting_confirmation');
end;
$$;

revoke all on function public.mark_payment_claimed(uuid)
  from public, anon, authenticated;
grant execute on function public.mark_payment_claimed(uuid) to authenticated;

revoke all on function public.confirm_payment(uuid)
  from public, anon, authenticated;
grant execute on function public.confirm_payment(uuid) to authenticated;
