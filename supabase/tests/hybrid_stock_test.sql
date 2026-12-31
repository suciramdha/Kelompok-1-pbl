-- Verifikasi stok hybrid sesudah migrasi 20261230160000_hybrid_stock.sql,
-- 20261230163000_hybrid_stock_trigger_privileges.sql, dan
-- 20261231200000_hybrid_stock_trigger_hardening.sql diterapkan lewat
-- Dashboard. Jalankan utuh; transaksi selalu rollback.
--
-- Prasyarat: ada profil owner, profil user, dan outlet aktif di dev.
-- Script membuat katalog/order tes hanya di dalam transaksi.
begin;

do $$
declare
  v_owner_id uuid;
  v_user_id uuid;
  v_outlet_id uuid;
  v_category_id uuid;
  v_menu_id uuid;
  v_prasmanan_id uuid;
  v_group_add_id uuid;
  v_group_pras_id uuid;
  v_option_add_id uuid;
  v_option_pras_id uuid;
  v_stock_id uuid;
  v_order_id uuid;
  v_reservations jsonb;
  v_rejected boolean;
  v_quantity integer;
begin
  select id into v_owner_id
  from public.profiles where role = 'owner' order by created_at limit 1;
  select id into v_user_id
  from public.profiles where role = 'user' order by created_at limit 1;
  select id into v_outlet_id
  from public.outlets where is_active order by created_at limit 1;
  if v_owner_id is null or v_user_id is null or v_outlet_id is null then
    raise exception 'test prerequisite missing: owner/user profile or outlet';
  end if;

  if has_function_privilege('anon', 'public.touch_stock_item_updated_at()', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.touch_stock_item_updated_at()', 'EXECUTE') then
    raise exception 'touch_stock_item_updated_at EXECUTE exposed to anon/authenticated';
  end if;
  if exists (
    select 1
    from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'touch_stock_item_updated_at'
      and (p.prosecdef
           or not exists (
             select 1
             from pg_catalog.unnest(coalesce(p.proconfig, array[]::text[])) as cfg
             where cfg = 'search_path=pg_catalog'
           ))
  ) then
    raise exception 'touch_stock_item_updated_at must be security invoker with search_path=pg_catalog';
  end if;
  if has_function_privilege('anon', 'public.release_stock_on_order_cancel()', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.release_stock_on_order_cancel()', 'EXECUTE') then
    raise exception 'release_stock_on_order_cancel EXECUTE exposed to anon/authenticated';
  end if;
  if has_function_privilege('anon', 'public.reserve_stock_for_order(jsonb)', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.reserve_stock_for_order(jsonb)', 'EXECUTE') then
    raise exception 'reserve_stock_for_order EXECUTE exposed to anon/authenticated';
  end if;
  if has_function_privilege('anon', 'public.checkout_quote_internal(uuid, jsonb, public.fulfillment, uuid)', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.checkout_quote_internal(uuid, jsonb, public.fulfillment, uuid)', 'EXECUTE') then
    raise exception 'checkout_quote_internal EXECUTE exposed to anon/authenticated';
  end if;
  if not has_function_privilege('authenticated', 'public.owner_adjust_topping_stock(uuid, integer)', 'EXECUTE')
     or has_function_privilege('anon', 'public.owner_adjust_topping_stock(uuid, integer)', 'EXECUTE') then
    raise exception 'owner_adjust_topping_stock EXECUTE must be authenticated-only';
  end if;
  if not has_function_privilege('authenticated', 'public.owner_set_topping_stock(uuid, text, boolean, integer, integer, integer)', 'EXECUTE')
     or has_function_privilege('anon', 'public.owner_set_topping_stock(uuid, text, boolean, integer, integer, integer)', 'EXECUTE') then
    raise exception 'owner_set_topping_stock EXECUTE must be authenticated-only';
  end if;
  if not has_function_privilege('authenticated', 'public.owner_adjust_menu_stock(uuid, integer)', 'EXECUTE')
     or has_function_privilege('anon', 'public.owner_adjust_menu_stock(uuid, integer)', 'EXECUTE') then
    raise exception 'owner_adjust_menu_stock EXECUTE must be authenticated-only';
  end if;
  if not has_function_privilege('authenticated', 'public.owner_set_menu_stock(uuid, boolean, integer, integer, integer)', 'EXECUTE')
     or has_function_privilege('anon', 'public.owner_set_menu_stock(uuid, boolean, integer, integer, integer)', 'EXECUTE') then
    raise exception 'owner_set_menu_stock EXECUTE must be authenticated-only';
  end if;

  insert into public.categories (name, sort_order)
  values ('Tes Stok Hybrid', 99990)
  returning id into v_category_id;

  insert into public.menus (
    name, category_id, base_price, is_available, sort_order,
    track_stock, stock_quantity, stock_low_threshold
  ) values (
    'Ayam Penyet Tes Stok', v_category_id, 1000, true, 99990,
    true, 2, 1
  ) returning id into v_menu_id;

  insert into public.menus (
    name, category_id, base_price, is_available, sort_order,
    track_stock, stock_quantity, stock_low_threshold
  ) values (
    'Seblak Prasmanan Tes Stok', v_category_id, 1000, true, 99991,
    false, 0, 5
  ) returning id into v_prasmanan_id;

  insert into public.stock_items (name, track_stock, quantity, low_threshold)
  values ('Ceker Tes Stok Hybrid', true, 3, 1)
  returning id into v_stock_id;

  insert into public.option_groups (name, type, sort_order)
  values ('Topping Tambahan Tes Stok', 'multi', 99990)
  returning id into v_group_add_id;
  insert into public.option_groups (name, type, sort_order)
  values ('Topping Prasmanan Tes Stok', 'multi', 99991)
  returning id into v_group_pras_id;

  insert into public.options (
    group_id, name, price_delta, max_qty, sort_order, stock_item_id
  ) values (
    v_group_add_id, 'Ceker Tes Stok Hybrid', 100, 5, 10, v_stock_id
  ) returning id into v_option_add_id;
  insert into public.options (
    group_id, name, price_delta, max_qty, sort_order, stock_item_id
  ) values (
    v_group_pras_id, 'Ceker Tes Stok Hybrid', 100, 5, 10, v_stock_id
  ) returning id into v_option_pras_id;

  -- Agregat topping bersama: 2 menu x 1 ceker tambahan + 1 prasmanan x
  -- 1 ceker = 3, tepat menghabiskan stok. Menu porsi berkurang 2.
  v_reservations := public.reserve_stock_for_order(jsonb_build_array(
    jsonb_build_object(
      'menu_id', v_menu_id, 'qty', 2,
      'options', jsonb_build_array(jsonb_build_object(
        'option_id', v_option_add_id, 'stock_item_id', v_stock_id, 'qty', 1
      ))
    ),
    jsonb_build_object(
      'menu_id', v_prasmanan_id, 'qty', 1,
      'options', jsonb_build_array(jsonb_build_object(
        'option_id', v_option_pras_id, 'stock_item_id', v_stock_id, 'qty', 1
      ))
    )
  ));
  if jsonb_array_length(v_reservations) <> 2 then
    raise exception 'expected one menu and one shared topping reservation: %',
      v_reservations;
  end if;
  select stock_quantity into v_quantity from public.menus where id = v_menu_id;
  if v_quantity <> 0 then
    raise exception 'menu stock not decremented to zero: %', v_quantity;
  end if;
  select quantity into v_quantity from public.stock_items where id = v_stock_id;
  if v_quantity <> 0 then
    raise exception 'shared topping stock not decremented to zero: %', v_quantity;
  end if;

  insert into public.orders (
    order_number, user_id, outlet_id, status, payment_status,
    payment_method, fulfillment, subtotal, total
  ) values (
    'TES-STOK-' || replace(gen_random_uuid()::text, '-', ''),
    v_user_id, v_outlet_id, 'confirmed', 'unpaid', 'cash', 'pickup', 3000, 3000
  ) returning id into v_order_id;

  insert into public.order_stock_reservations (
    order_id, menu_id, stock_item_id, quantity
  )
  select v_order_id,
         nullif(value ->> 'menu_id', '')::uuid,
         nullif(value ->> 'stock_item_id', '')::uuid,
         (value ->> 'quantity')::integer
  from jsonb_array_elements(v_reservations);

  -- Cancel dari confirmed mengembalikan menu dan topping bersama.
  update public.orders set status = 'cancelled' where id = v_order_id;
  select stock_quantity into v_quantity from public.menus where id = v_menu_id;
  if v_quantity <> 2 then
    raise exception 'menu stock not restored on cancel: %', v_quantity;
  end if;
  select quantity into v_quantity from public.stock_items where id = v_stock_id;
  if v_quantity <> 3 then
    raise exception 'topping stock not restored on cancel: %', v_quantity;
  end if;
  if exists (
    select 1 from public.order_stock_reservations
    where order_id = v_order_id and released_at is null
  ) then
    raise exception 'reservations not marked released';
  end if;

  -- Kebutuhan agregat melebihi stok harus gagal tanpa pengurangan sebagian.
  v_rejected := false;
  begin
    perform public.reserve_stock_for_order(jsonb_build_array(
      jsonb_build_object(
        'menu_id', v_menu_id, 'qty', 1,
        'options', jsonb_build_array(jsonb_build_object(
          'option_id', v_option_add_id, 'stock_item_id', v_stock_id, 'qty', 2
        ))
      ),
      jsonb_build_object(
        'menu_id', v_prasmanan_id, 'qty', 1,
        'options', jsonb_build_array(jsonb_build_object(
          'option_id', v_option_pras_id, 'stock_item_id', v_stock_id, 'qty', 2
        ))
      )
    ));
  exception when raise_exception then
    if sqlerrm <> 'topping_stock_insufficient' then raise; end if;
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'aggregate topping shortage unexpectedly accepted';
  end if;
  select stock_quantity into v_quantity from public.menus where id = v_menu_id;
  if v_quantity <> 2 then
    raise exception 'failed reserve partially decremented menu stock: %', v_quantity;
  end if;

  -- RPC owner atomik dan guard quantity basi.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_owner_id, 'role', 'authenticated')::text,
    true
  );
  perform set_config('role', 'authenticated', true);
  if public.owner_adjust_topping_stock(v_stock_id, 1) <> 4 then
    raise exception 'owner topping adjust failed';
  end if;
  v_rejected := false;
  begin
    perform public.owner_set_topping_stock(
      v_stock_id, 'Ceker Tes Stok Hybrid', true, 99, 1, 3
    );
  exception when raise_exception then
    if sqlerrm <> 'stock_changed' then raise; end if;
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'stale owner stock set unexpectedly accepted';
  end if;

  -- User biasa tidak bisa RPC owner dan tidak melihat reservasi.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_id, 'role', 'authenticated')::text,
    true
  );
  v_rejected := false;
  begin
    perform public.owner_adjust_topping_stock(v_stock_id, 1);
  exception when insufficient_privilege then
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'non-owner stock RPC unexpectedly allowed';
  end if;
  v_rejected := false;
  begin
    perform 1 from public.order_stock_reservations limit 1;
  exception when insufficient_privilege then
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'reservations exposed to authenticated user';
  end if;

  perform set_config('role', 'postgres', true);
end;
$$;

rollback;
