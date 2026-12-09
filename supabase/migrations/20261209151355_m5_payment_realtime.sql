-- M5 — Realtime pesanan dan RPC status pembayaran.
-- Kontrak: unpaid -> waiting_confirmation oleh pemilik (mark_payment_claimed),
-- lalu waiting_confirmation/unpaid -> paid oleh staf (confirm_payment).
-- Semua fungsi security definer + set search_path = public, dan memeriksa
-- auth.uid() sendiri (tidak mengandalkan RLS di dalam definer).

-- ---------------------------------------------------------------- realtime

alter publication supabase_realtime
  add table public.orders, public.order_status_history;

-- ------------------------------------------------------- mark_payment_claimed

create or replace function public.mark_payment_claimed(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_payment_status public.payment_status;
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  select payment_status into v_payment_status
  from public.orders
  where id = p_order_id and user_id = v_user
  for update;

  if v_payment_status is null then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  if v_payment_status <> 'unpaid' then
    raise exception 'payment_not_unpaid' using errcode = 'P0001';
  end if;

  update public.orders
  set payment_status = 'waiting_confirmation'
  where id = p_order_id and payment_status = 'unpaid';
end;
$$;

-- ------------------------------------------------------------ confirm_payment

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

-- ---------------------------------------------------------------- hak eksekusi

revoke all on function public.mark_payment_claimed(uuid)
  from public, anon, authenticated;
grant execute on function public.mark_payment_claimed(uuid) to authenticated;

revoke all on function public.confirm_payment(uuid)
  from public, anon, authenticated;
grant execute on function public.confirm_payment(uuid) to authenticated;
