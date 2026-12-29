-- Verifikasi jam operasional outlet sesudah migrasi diterapkan.
-- Jalankan utuh; transaksi selalu rollback dan tidak meninggalkan perubahan.
begin;

do $$
declare
  v_outlet public.outlets%rowtype;
  v_status record;
  v_user_id uuid;
  v_menu_id uuid;
  v_items jsonb;
  v_closed_rejected boolean := false;
begin
  select *
    into v_outlet
  from public.outlets
  where is_active
  order by created_at
  limit 1;

  if v_outlet.id is null then
    raise exception 'test prerequisite missing: active outlet';
  end if;

  update public.outlets
  set opening_time = time '10:00',
      closing_time = time '22:00',
      temporarily_closed = false,
      timezone = 'Asia/Jakarta'
  where id = v_outlet.id;

  -- 02:59 UTC = 09:59 WIB, sebelum buka.
  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 02:59:00+00');
  if v_status.is_open then
    raise exception 'expected closed before opening';
  end if;
  if v_status.next_change_at <> timestamptz '2026-12-29 03:00:00+00' then
    raise exception 'wrong next opening: %', v_status.next_change_at;
  end if;

  -- Tepat jam buka sudah buka; tepat jam tutup sudah tutup.
  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 03:00:00+00');
  if not v_status.is_open then
    raise exception 'expected open at opening time';
  end if;

  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 14:59:00+00');
  if not v_status.is_open then
    raise exception 'expected open before closing time';
  end if;

  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 15:00:00+00');
  if v_status.is_open then
    raise exception 'expected closed at closing time';
  end if;

  -- Tutup lewat tengah malam: 16.00-01.00 WIB.
  update public.outlets
  set opening_time = time '16:00',
      closing_time = time '01:00'
  where id = v_outlet.id;

  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 17:30:00+00');
  if not v_status.is_open then
    raise exception 'expected open after midnight in overnight range';
  end if;

  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 18:00:00+00');
  if v_status.is_open then
    raise exception 'expected closed at overnight closing time';
  end if;

  -- Jam sama berarti 24 jam.
  update public.outlets
  set opening_time = time '10:00',
      closing_time = time '10:00'
  where id = v_outlet.id;

  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 20:00:00+00');
  if not v_status.is_open or v_status.next_change_at is not null then
    raise exception 'expected 24 hour outlet to stay open';
  end if;

  -- Tutup sementara menang atas jadwal dan 24 jam.
  update public.outlets
  set temporarily_closed = true
  where id = v_outlet.id;

  select * into v_status
  from public.outlet_status(timestamptz '2026-12-29 05:00:00+00');
  if v_status.is_open or not v_status.temporarily_closed then
    raise exception 'expected temporarily closed outlet to be closed';
  end if;

  -- checkout_quote_internal adalah gerbang bersama preview_checkout dan
  -- create_order. Saat tutup sementara, keduanya harus outlet_closed.
  select id into v_user_id from public.profiles order by created_at limit 1;
  select id into v_menu_id
  from public.menus
  where is_available
  order by created_at
  limit 1;

  if v_user_id is null or v_menu_id is null then
    raise exception 'test prerequisite missing: profile or available menu';
  end if;

  v_items := jsonb_build_array(
    jsonb_build_object(
      'menu_id', v_menu_id,
      'quantity', 1,
      'options', '[]'::jsonb
    )
  );

  begin
    perform *
    from public.checkout_quote_internal(
      v_user_id,
      v_items,
      'pickup'::public.fulfillment,
      null
    );
  exception
    when raise_exception then
      if sqlerrm <> 'outlet_closed' then
        raise;
      end if;
      v_closed_rejected := true;
  end;

  if not v_closed_rejected then
    raise exception 'expected checkout quote to reject closed outlet';
  end if;

  -- Pesanan lama tidak boleh ikut terpengaruh: fungsi status/pembayaran
  -- kasir tidak memakai gerbang outlet_closed.
  if pg_get_functiondef(
       'public.update_order_status(uuid, public.order_status)'::regprocedure
     ) like '%outlet_closed%' then
    raise exception 'update_order_status must not check outlet hours';
  end if;

  if pg_get_functiondef(
       'public.confirm_payment(uuid)'::regprocedure
     ) like '%outlet_closed%' then
    raise exception 'confirm_payment must not check outlet hours';
  end if;
end;
$$;

rollback;
