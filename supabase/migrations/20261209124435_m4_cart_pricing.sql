-- M4 — harga keranjang dan perbaikan create_order.
-- Satu sumber perhitungan: menu_unit_price(). View cart_lines menghitung ulang
-- harga dari master setiap kali dibaca; cart_items tidak menyimpan harga.

-- ---------------------------------------------------------------- harga satuan

-- base_price + Σ(delta opsi × qty opsi). Delta memakai override menu_options.
-- Raise bila menu tidak ada, opsi tidak ditawarkan menu, tidak aktif, qty tidak
-- valid, atau option_id duplikat.
create or replace function public.menu_unit_price(
  p_menu_id uuid,
  p_options jsonb
)
returns integer
language plpgsql
stable
set search_path = public
as $$
declare
  v_total integer;
  v_option jsonb;
  v_option_id uuid;
  v_option_qty integer;
  v_delta integer;
  v_max_qty integer;
  v_is_active boolean;
begin
  select base_price into v_total
  from public.menus
  where id = p_menu_id;

  if v_total is null then
    raise exception 'menu_not_found' using errcode = 'P0001';
  end if;

  if p_options is null then
    return v_total;
  end if;

  if jsonb_typeof(p_options) <> 'array' then
    raise exception 'invalid_option' using errcode = 'P0001';
  end if;

  if (select count(*) from jsonb_array_elements(p_options))
     <> (select count(distinct value ->> 'option_id')
         from jsonb_array_elements(p_options)) then
    raise exception 'invalid_option' using errcode = 'P0001';
  end if;

  for v_option in select value from jsonb_array_elements(p_options)
  loop
    v_option_id := nullif(v_option ->> 'option_id', '')::uuid;
    v_option_qty := coalesce((v_option ->> 'quantity')::integer, 1);

    if v_option_id is null or v_option_qty <= 0 then
      raise exception 'invalid_option' using errcode = 'P0001';
    end if;

    select coalesce(mo.price_delta_override, o.price_delta),
           o.max_qty,
           o.is_active
      into v_delta, v_max_qty, v_is_active
    from public.menu_options mo
    join public.options o on o.id = mo.option_id
    where mo.menu_id = p_menu_id
      and mo.option_id = v_option_id;

    if v_delta is null then
      raise exception 'option_not_available' using errcode = 'P0001';
    end if;

    if not v_is_active then
      raise exception 'option_not_available' using errcode = 'P0001';
    end if;

    if v_option_qty > v_max_qty then
      raise exception 'invalid_option_quantity' using errcode = 'P0001';
    end if;

    v_total := v_total + v_delta * v_option_qty;
  end loop;

  return v_total;
end;
$$;

revoke all on function public.menu_unit_price(uuid, jsonb)
  from public, anon, authenticated;
grant execute on function public.menu_unit_price(uuid, jsonb)
  to authenticated;

-- ---------------------------------------------------------------- view keranjang

-- Hanya opsi yang masih ditawarkan menu ikut ditampilkan dan dihitung.
create or replace view public.cart_lines
with (security_invoker = true)
as
select
  c.id as cart_id,
  ci.id as cart_item_id,
  ci.menu_id,
  m.slug::text as slug,
  m.name,
  m.image_url,
  ci.quantity,
  ci.note,
  m.is_available,
  coalesce(o.options, '[]'::jsonb) as options,
  public.menu_unit_price(ci.menu_id, coalesce(o.options, '[]'::jsonb))
    as unit_price,
  public.menu_unit_price(ci.menu_id, coalesce(o.options, '[]'::jsonb))
    * ci.quantity as line_total
from public.cart_items ci
join public.carts c on c.id = ci.cart_id
join public.menus m on m.id = ci.menu_id
left join lateral (
  select jsonb_agg(
           jsonb_build_object(
             'group_label', og.name,
             'option_label', o.name,
             'delta', coalesce(mo.price_delta_override, o.price_delta),
             'qty', cio.quantity
           )
           order by og.sort_order, o.sort_order, o.id
         ) as options
  from public.cart_item_options cio
  join public.menu_options mo
    on mo.menu_id = ci.menu_id and mo.option_id = cio.option_id
  join public.options o on o.id = cio.option_id
  join public.option_groups og on og.id = o.group_id
  where cio.cart_item_id = ci.id
) o on true;

revoke all on public.cart_lines from public, anon, authenticated;
grant select on public.cart_lines to authenticated;

-- ---------------------------------------------------------------- create_order

-- p_items: [{"menu_id": uuid, "quantity": int, "note": text?,
--            "options": [{"option_id": uuid, "quantity": int?}]}]
-- Harga satuan termasuk opsi dihitung menu_unit_price(); client tidak pernah
-- mengirim nominal. line_total = harga satuan × quantity menu.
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
      v_opt_qty := coalesce((v_opt ->> 'quantity')::integer, 1);

      select o.name,
             og.name,
             coalesce(mo.price_delta_override, o.price_delta)
        into v_opt_name, v_group_label, v_opt_delta
      from public.menu_options mo
      join public.options o on o.id = mo.option_id
      join public.option_groups og on og.id = o.group_id
      where mo.menu_id = v_menu_id and mo.option_id = v_opt_id;

      v_opts_out := v_opts_out || jsonb_build_object(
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
