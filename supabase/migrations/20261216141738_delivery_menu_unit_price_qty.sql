-- Quote checkout dari server: preview dan create_order berbagi satu hitungan.
-- Delivery tidak dinyalakan di sini; nilai outlet tetap apa adanya.

-- 'qty' adalah kunci opsi cart_lines dan 'quantity' kunci p_items create_order.
-- Keduanya dibaca di sini agar bentuk JSON ke klien tidak berubah.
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
    v_option_qty := coalesce(
      (v_option ->> 'quantity')::integer,
      (v_option ->> 'qty')::integer,
      1
    );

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
