-- Verifikasi idempotency checkout sesudah migrasi
-- 20261231180000_checkout_idempotency.sql diterapkan lewat Dashboard.
-- Jalankan utuh; transaksi selalu rollback, tidak ada data tes tertinggal.
--
-- Prasyarat: ada profil owner, profil user, dan outlet aktif di dev.
-- Outlet aktif dibuat buka 24 jam hanya di dalam transaksi rollback ini.
-- Race dua sesi sungguhan tidak bisa dibuktikan satu sesi SQL; script ini
-- membuktikan replay, konflik payload, kunci sama beda user, dan unique
-- index yang menjadi wasit race.
begin;

do $$
declare
  v_owner_id uuid;
  v_user_id uuid;
  v_outlet_id uuid;
  v_category_id uuid;
  v_menu_id uuid;
  v_menu2_id uuid;
  v_group_id uuid;
  v_option_id uuid;
  v_option2_id uuid;
  v_key uuid := gen_random_uuid();
  v_first_number text;
  v_retry_number text;
  v_other_number text;
  v_quantity integer;
  v_count integer;
  v_rejected boolean;
  v_constraint_name text;
  v_items jsonb;
  v_items_reordered jsonb;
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

  if not has_function_privilege(
       'authenticated',
       'public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text, uuid)',
       'EXECUTE'
     )
     or has_function_privilege(
       'anon',
       'public.create_order(jsonb, public.fulfillment, public.payment_method, uuid, text, uuid)',
       'EXECUTE'
     ) then
    raise exception 'create_order EXECUTE must be authenticated-only';
  end if;

  if not exists (
    select 1 from pg_indexes
    where schemaname = 'public'
      and tablename = 'orders'
      and indexname = 'orders_user_client_request_unique'
  ) then
    raise exception 'orders_user_client_request_unique index missing';
  end if;

  update public.outlets
  set opening_time = time '00:00',
      closing_time = time '00:00',
      temporarily_closed = false
  where id = v_outlet_id;

  insert into public.categories (name, sort_order)
  values ('Tes Idempotency Checkout', 99980)
  returning id into v_category_id;

  insert into public.menus (
    name, category_id, base_price, is_available, sort_order,
    track_stock, stock_quantity, stock_low_threshold
  ) values (
    'Menu Tes Idempotency', v_category_id, 1000, true, 99980,
    true, 5, 1
  ) returning id into v_menu_id;

  insert into public.menus (
    name, category_id, base_price, is_available, sort_order,
    track_stock, stock_quantity, stock_low_threshold
  ) values (
    'Menu Tes Idempotency Dua', v_category_id, 1000, true, 99981,
    false, 0, 5
  ) returning id into v_menu2_id;

  insert into public.option_groups (name, type, sort_order)
  values ('Opsi Tes Idempotency', 'multi', 99980)
  returning id into v_group_id;
  insert into public.options (group_id, name, price_delta, max_qty, sort_order)
  values (v_group_id, 'Opsi A Tes Idempotency', 0, 5, 10)
  returning id into v_option_id;
  insert into public.options (group_id, name, price_delta, max_qty, sort_order)
  values (v_group_id, 'Opsi B Tes Idempotency', 0, 5, 20)
  returning id into v_option2_id;

  -- Wajib tautkan grup ke menu dulu: trigger menu_options_validate menolak menu_options tanpa menu_option_groups.
  insert into public.menu_option_groups (menu_id, group_id, sort_order)
  values (v_menu_id, v_group_id, 10);

  insert into public.menu_options (menu_id, option_id, sort_order)
  values (v_menu_id, v_option_id, 10), (v_menu_id, v_option2_id, 20);

  v_items := jsonb_build_array(
    jsonb_build_object(
      'menu_id', v_menu_id,
      'quantity', 2,
      'note', 'tidak pedas',
      'options', jsonb_build_array(
        jsonb_build_object('option_id', v_option_id, 'quantity', 1),
        jsonb_build_object('option_id', v_option2_id, 'quantity', 1)
      )
    ),
    jsonb_build_object(
      'menu_id', v_menu2_id, 'quantity', 1, 'options', '[]'::jsonb
    )
  );
  -- Isi sama, urutan item dan opsi dibalik: tetap retry yang sama.
  v_items_reordered := jsonb_build_array(
    jsonb_build_object(
      'menu_id', v_menu2_id, 'quantity', 1, 'options', '[]'::jsonb
    ),
    jsonb_build_object(
      'menu_id', v_menu_id,
      'quantity', 2,
      'note', 'tidak pedas',
      'options', jsonb_build_array(
        jsonb_build_object('option_id', v_option2_id, 'quantity', 1),
        jsonb_build_object('option_id', v_option_id, 'quantity', 1)
      )
    )
  );

  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_id, 'role', 'authenticated')::text,
    true
  );
  perform set_config('role', 'authenticated', true);

  v_first_number := public.create_order(
    v_items, 'pickup', 'cash', null, 'catatan tes', v_key
  );
  select stock_quantity into v_quantity
  from public.menus where id = v_menu_id;
  if v_quantity <> 3 then
    raise exception 'first checkout stock expected 3, got %', v_quantity;
  end if;

  -- Retry kunci + payload sama: nomor sama, satu order, stok sekali.
  v_retry_number := public.create_order(
    v_items_reordered, 'pickup', 'cash', null, 'catatan tes', v_key
  );
  if v_retry_number <> v_first_number then
    raise exception 'retry returned different order: % vs %',
      v_retry_number, v_first_number;
  end if;
  select count(*) into v_count
  from public.orders
  where user_id = v_user_id and client_request_id = v_key;
  if v_count <> 1 then
    raise exception 'retry created % orders for one key', v_count;
  end if;
  select stock_quantity into v_quantity
  from public.menus where id = v_menu_id;
  if v_quantity <> 3 then
    raise exception 'retry decremented stock again: %', v_quantity;
  end if;

  -- Kunci sama, payload beda: konflik jelas, stok tidak berubah.
  v_rejected := false;
  begin
    perform public.create_order(
      jsonb_build_array(jsonb_build_object(
        'menu_id', v_menu_id, 'quantity', 1, 'options', '[]'::jsonb
      )),
      'pickup', 'cash', null, 'catatan tes', v_key
    );
  exception when raise_exception then
    if sqlerrm <> 'checkout_idempotency_conflict' then raise; end if;
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'same key with different payload unexpectedly accepted';
  end if;
  select stock_quantity into v_quantity
  from public.menus where id = v_menu_id;
  if v_quantity <> 3 then
    raise exception 'conflict changed stock: %', v_quantity;
  end if;

  -- User berbeda boleh memakai UUID yang sama untuk payload yang sama.
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', v_owner_id, 'role', 'authenticated')::text,
    true
  );
  v_other_number := public.create_order(
    v_items, 'pickup', 'cash', null, 'catatan tes', v_key
  );
  if v_other_number = v_first_number then
    raise exception 'different user replayed first user order';
  end if;
  select stock_quantity into v_quantity
  from public.menus where id = v_menu_id;
  if v_quantity <> 1 then
    raise exception 'different user checkout stock expected 1, got %',
      v_quantity;
  end if;

  perform set_config('role', 'postgres', true);

  -- Wasit race: insert langsung kunci sama untuk user yang sama ditolak
  -- unique index, walau advisory lock RPC dilewati.
  v_rejected := false;
  begin
    insert into public.orders (
      order_number, user_id, outlet_id, status, payment_status,
      payment_method, fulfillment, subtotal, total,
      client_request_id, checkout_payload_hash
    ) values (
      'TES-IDEM-' || replace(gen_random_uuid()::text, '-', ''),
      v_user_id, v_outlet_id, 'confirmed', 'unpaid',
      'cash', 'pickup', 1000, 1000,
      v_key, 'hash-duplikat-tes'
    );
  exception when unique_violation then
    get stacked diagnostics v_constraint_name = constraint_name;
    if v_constraint_name <> 'orders_user_client_request_unique' then
      raise exception 'unexpected unique constraint: %', v_constraint_name;
    end if;
    v_rejected := true;
  end;
  if not v_rejected then
    raise exception 'unique index allowed duplicate user/client_request_id';
  end if;
end;
$$;

rollback;
