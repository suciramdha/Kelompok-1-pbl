-- Cek fulfillment sebelum payment menjaga urutan error lama; validasi dan
-- hitungan sisanya ada di checkout_quote_internal().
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
  v_quote record;
  v_outlet public.outlets%rowtype;
  v_address public.addresses%rowtype;
  v_item jsonb;
  v_opt jsonb;
  v_items_out jsonb;
  v_subtotal integer;
  v_delivery_fee integer;
  v_service_fee integer;
  v_total integer;
  v_order_id uuid;
  v_order_number text;
  v_item_id uuid;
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

  -- Satu record: rowtype outlet/address tidak boleh ikut daftar INTO
  -- banyak item di plpgsql.
  select * into v_quote
  from public.checkout_quote_internal(
         v_user, p_items, p_fulfillment, p_address_id
       ) q;

  v_outlet := v_quote.quote_outlet;
  v_address := v_quote.quote_address;
  v_items_out := v_quote.quote_items;
  v_subtotal := v_quote.quote_subtotal;
  v_delivery_fee := v_quote.quote_delivery_fee;
  v_service_fee := v_quote.quote_service_fee;
  v_total := v_quote.quote_total;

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

revoke all on function public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text)
  from public, anon, authenticated;
grant execute on function public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text)
  to authenticated;
