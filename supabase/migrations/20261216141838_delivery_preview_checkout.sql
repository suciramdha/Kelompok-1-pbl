-- Item diambil dari keranjang milik sesi; klien tidak mengirim item atau nominal.
create or replace function public.preview_checkout(
  p_fulfillment public.fulfillment,
  p_address_id uuid default null
)
returns table (
  subtotal integer,
  delivery_fee integer,
  service_fee integer,
  total integer,
  distance_km double precision
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_items jsonb;
begin
  if v_user is null then
    raise exception 'auth_required' using errcode = '42501';
  end if;

  if p_fulfillment is null then
    raise exception 'fulfillment_required' using errcode = 'P0001';
  end if;

  -- Opsi sengaja tidak disaring menu_options: opsi yang sudah tidak ditawarkan
  -- harus gagal option_not_available, sama seperti create_order.
  select coalesce(
           jsonb_agg(
             jsonb_build_object(
               'menu_id', ci.menu_id,
               'quantity', ci.quantity,
               'note', ci.note,
               'options', coalesce(
                 (
                   select jsonb_agg(
                            jsonb_build_object(
                              'option_id', cio.option_id,
                              'quantity', cio.quantity
                            )
                            order by cio.created_at, cio.option_id
                          )
                   from public.cart_item_options cio
                   where cio.cart_item_id = ci.id
                 ),
                 '[]'::jsonb
               )
             )
             order by ci.created_at, ci.id
           ),
           '[]'::jsonb
         )
    into v_items
  from public.carts c
  join public.cart_items ci on ci.cart_id = c.id
  where c.user_id = v_user;

  select q.quote_subtotal,
         q.quote_delivery_fee,
         q.quote_service_fee,
         q.quote_total,
         q.quote_distance_km
    into subtotal, delivery_fee, service_fee, total, distance_km
  from public.checkout_quote_internal(
         v_user, v_items, p_fulfillment, p_address_id
       ) q;

  return next;
  return;
end;
$$;

revoke all on function public.preview_checkout(public.fulfillment, uuid)
  from public, anon, authenticated;
grant execute on function public.preview_checkout(public.fulfillment, uuid)
  to authenticated;
