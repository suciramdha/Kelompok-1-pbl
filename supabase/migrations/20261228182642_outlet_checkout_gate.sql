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
