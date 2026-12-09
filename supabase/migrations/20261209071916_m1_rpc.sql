-- M1 — RPC transaksi.
-- Kontrak ada di docs/architecture/data-model.md §9.
-- Semua fungsi security definer + set search_path = public, dan memeriksa
-- auth.uid() sendiri (tidak mengandalkan RLS di dalam definer).

-- ---------------------------------------------------------------- nomor pesanan

create or replace function public.next_order_number()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_date date := (now() at time zone 'Asia/Jakarta')::date;
  v_seq integer;
begin
  insert into public.order_number_counters as c (order_date, last_number)
  values (v_date, 1)
  on conflict (order_date) do update
    set last_number = c.last_number + 1,
        updated_at = now()
  returning last_number into v_seq;

  return 'SLK-' || to_char(v_date, 'YYYYMMDD') || '-' ||
    lpad(v_seq::text, greatest(3, length(v_seq::text)), '0');
end;
$$;

-- ---------------------------------------------------------------- create_order

-- p_items: [{"menu_id": uuid, "quantity": int, "note": text?,
--            "options": [{"option_id": uuid, "quantity": int?}]}]
-- Harga dihitung ulang dari master; client tidak pernah mengirim nominal.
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
  v_outlet public.outlets%rowtype;
  v_address public.addresses%rowtype;
  v_item jsonb;
  v_opt jsonb;
  v_menu public.menus%rowtype;
  v_menu_id uuid;
  v_qty integer;
  v_line integer;
  v_opt_id uuid;
  v_opt_qty integer;
  v_opt_delta integer;
  v_opt_name text;
  v_opt_active boolean;
  v_opt_max integer;
  v_group_label text;
  v_has_options boolean;
  v_opts_out jsonb;
  v_items_out jsonb := '[]'::jsonb;
  v_subtotal integer := 0;
  v_delivery_fee integer := 0;
  v_service_fee integer := 0;
  v_total integer;
  v_distance double precision;
  v_order_id uuid;
  v_order_number text;
  v_item_id uuid;
  v_item_count integer := 0;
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

  if p_fulfillment = 'delivery' and not v_outlet.delivery_enabled then
    raise exception 'delivery_disabled' using errcode = 'P0001';
  end if;

  if p_address_id is not null then
    select * into v_address
    from public.addresses
    where id = p_address_id and user_id = v_user;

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

    v_line := v_menu.base_price * v_qty;
    v_has_options := false;
    v_opts_out := '[]'::jsonb;

    if v_item ? 'options' and jsonb_typeof(v_item -> 'options') = 'array' then
      for v_opt in select value from jsonb_array_elements(v_item -> 'options')
      loop
        v_opt_id := nullif(v_opt ->> 'option_id', '')::uuid;
        v_opt_qty := coalesce((v_opt ->> 'quantity')::integer, 1);

        if v_opt_id is null or v_opt_qty <= 0 then
          raise exception 'invalid_option' using errcode = 'P0001';
        end if;

        select o.name, og.name,
               coalesce(mo.price_delta_override, o.price_delta),
               o.is_active, o.max_qty
          into v_opt_name, v_group_label, v_opt_delta, v_opt_active, v_opt_max
        from public.menu_options mo
        join public.options o on o.id = mo.option_id
        join public.option_groups og on og.id = o.group_id
        where mo.menu_id = v_menu_id and mo.option_id = v_opt_id;

        if v_opt_name is null then
          raise exception 'option_not_available' using errcode = 'P0001';
        end if;
        if not v_opt_active then
          raise exception 'option_not_available' using errcode = 'P0001';
        end if;
        if v_opt_qty > v_opt_max then
          raise exception 'invalid_option_quantity' using errcode = 'P0001';
        end if;

        v_line := v_line + v_opt_delta * v_opt_qty;
        v_has_options := true;
        v_opts_out := v_opts_out || jsonb_build_object(
          'group_label', v_group_label,
          'option_label', v_opt_name,
          'delta', v_opt_delta,
          'qty', v_opt_qty
        );
      end loop;
    end if;

    v_subtotal := v_subtotal + v_line;
    v_item_count := v_item_count + 1;

    v_items_out := v_items_out || jsonb_build_object(
      'menu_id', v_menu_id,
      'name', v_menu.name,
      'unit', v_menu.base_price,
      'qty', v_qty,
      'note', v_item ->> 'note',
      'is_customize', v_has_options,
      'line_total', v_line,
      'options', v_opts_out
    );
  end loop;

  if v_item_count = 0 then
    raise exception 'cart_empty' using errcode = 'P0001';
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

-- ---------------------------------------------------------------- cancel_order

create or replace function public.cancel_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_status public.order_status;
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  select status into v_status
  from public.orders
  where id = p_order_id and user_id = v_user;

  if v_status is null then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  if v_status <> 'confirmed' then
    raise exception 'order_not_cancellable' using errcode = 'P0001';
  end if;

  update public.orders set status = 'cancelled' where id = p_order_id;
end;
$$;

-- ---------------------------------------------------------------- update_order_status

create or replace function public.update_order_status(
  p_order_id uuid,
  p_status public.order_status
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  if not public.is_staff() then
    raise exception 'permission_denied' using errcode = '42501';
  end if;

  if p_status is null then
    raise exception 'invalid_status' using errcode = 'P0001';
  end if;

  if not exists (select 1 from public.orders where id = p_order_id) then
    raise exception 'order_not_found' using errcode = 'P0001';
  end if;

  update public.orders set status = p_status where id = p_order_id;
end;
$$;

-- ---------------------------------------------------------------- hak eksekusi

revoke all on function public.next_order_number() from public, anon, authenticated;

revoke all on function public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text)
  from public, anon, authenticated;
grant execute on function public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text)
  to authenticated;

revoke all on function public.cancel_order(uuid) from public, anon, authenticated;
grant execute on function public.cancel_order(uuid) to authenticated;

revoke all on function public.update_order_status(uuid, public.order_status)
  from public, anon, authenticated;
grant execute on function public.update_order_status(uuid, public.order_status)
  to authenticated;
