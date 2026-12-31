-- Idempotency checkout: satu client_request_id = satu niat memesan.
--
-- Client membuat UUID untuk satu isi checkout dan mempertahankannya saat
-- retry sesudah timeout. Server menyimpan kunci itu di orders bersama
-- sidik payload kanonis:
--   * kunci sama + payload sama  -> kembalikan order_number lama, tanpa
--     quote ulang dan tanpa mengurangi stok lagi;
--   * kunci sama + payload beda  -> checkout_idempotency_conflict;
--   * user berbeda boleh memakai UUID yang sama.
--
-- Advisory lock per (user, kunci) menyerialkan request bersamaan yang
-- sama, tetapi wasit terakhir tetap unique index
-- orders_user_client_request_unique. Bila insert kalah race unik,
-- transaksi/subtransaksi pemenang yang menentukan hasil dan pengurangan
-- stok request yang kalah ikut rollback.
--
-- client_request_id null tetap diterima untuk client lama sebelum
-- idempotency; jalur itu tidak idempoten. Client baru selalu mengirim
-- kunci. Migrasi ini hanya file lokal sampai diterapkan terpisah.

alter table public.orders
  add column if not exists client_request_id uuid,
  add column if not exists checkout_payload_hash text;

alter table public.orders
  drop constraint if exists orders_client_request_pair;
alter table public.orders
  add constraint orders_client_request_pair
  check (
    (client_request_id is null and checkout_payload_hash is null)
    or (client_request_id is not null and checkout_payload_hash is not null)
  );

create unique index if not exists orders_user_client_request_unique
  on public.orders (user_id, client_request_id)
  where client_request_id is not null;

comment on column public.orders.client_request_id is
  'UUID niat checkout dari client; unik per user untuk idempotency.';
comment on column public.orders.checkout_payload_hash is
  'SHA-256 payload checkout kanonis untuk membedakan retry sah dan konflik kunci.';

-- Signature lama diganti signature baru dengan parameter kunci ber-default
-- null, jadi client lama yang memanggil lima parameter bernama tetap jalan
-- sebagai jalur non-idempoten, bukan overload ambigu.
drop function if exists public.create_order(
  jsonb, public.fulfillment, public.payment_method, uuid, text
);

create function public.create_order(
  p_items jsonb,
  p_fulfillment public.fulfillment,
  p_payment_method public.payment_method,
  p_address_id uuid default null,
  p_note text default null,
  p_client_request_id uuid default null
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
  v_reservations jsonb;
  v_reservation jsonb;
  v_payload_hash text;
  v_existing_number text;
  v_existing_hash text;
  v_constraint_name text;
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

  if p_client_request_id is not null then
    -- Serialkan niat yang sama. Ini optimasi race dan penjaga urutan;
    -- unique index di bawah tetap wasit terakhir bila lock tidak ada
    -- atau request datang lewat jalur lain.
    perform pg_advisory_xact_lock(
      hashtextextended(v_user::text || ':' || p_client_request_id::text, 0)
    );

    -- Sidik payload kanonis: urutan item/opsi tidak penting, catatan
    -- kosong sama dengan null, alamat hanya berarti untuk delivery.
    -- Nilai mentah JSON dipakai agar payload cacat tetap dinilai fungsi
    -- quote dengan pesan bisnis yang sudah ada, bukan gagal cast di sini.
    select encode(
      sha256(convert_to(
        jsonb_build_object(
          'items', coalesce((
            select jsonb_agg(canonical_item order by canonical_item::text)
            from (
              select jsonb_build_object(
                'menu_id', lower(coalesce(item ->> 'menu_id', '')),
                'quantity', coalesce(item -> 'quantity', '0'::jsonb),
                'note', nullif(btrim(coalesce(item ->> 'note', '')), ''),
                'options', coalesce((
                  select jsonb_agg(canonical_option order by canonical_option::text)
                  from (
                    select jsonb_build_object(
                      'option_id', lower(coalesce(opt ->> 'option_id', '')),
                      'quantity', coalesce(
                        opt -> 'quantity', opt -> 'qty', '1'::jsonb
                      )
                    ) as canonical_option
                    from jsonb_array_elements(
                      case
                        when jsonb_typeof(item -> 'options') = 'array'
                          then item -> 'options'
                        else '[]'::jsonb
                      end
                    ) as opt
                  ) options_sorted
                ), '[]'::jsonb)
              ) as canonical_item
              from jsonb_array_elements(
                case
                  when jsonb_typeof(p_items) = 'array' then p_items
                  else '[]'::jsonb
                end
              ) as item
            ) items_sorted
          ), '[]'::jsonb),
          'fulfillment', p_fulfillment::text,
          'payment_method', p_payment_method::text,
          'address_id', case
            when p_fulfillment = 'delivery' then p_address_id::text
            else null
          end,
          'note', nullif(btrim(coalesce(p_note, '')), '')
        )::text,
        'UTF8'
      )),
      'hex'
    ) into v_payload_hash;

    select order_number, checkout_payload_hash
      into v_existing_number, v_existing_hash
    from public.orders
    where user_id = v_user
      and client_request_id = p_client_request_id;

    if v_existing_number is not null then
      if v_existing_hash is distinct from v_payload_hash then
        raise exception 'checkout_idempotency_conflict'
          using errcode = 'P0001';
      end if;
      -- Retry sah: pesanan lama adalah hasil final, walau outlet kini
      -- tutup atau stok kini habis. Tidak ada reservasi kedua.
      return v_existing_number;
    end if;
  end if;

  begin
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

    -- Kurangi stok di transaksi yang sama sebelum order dibuat. Bila
    -- insert order/item/pembayaran sesudah ini gagal, seluruh transaksi
    -- rollback termasuk pengurangan stok.
    v_reservations := public.reserve_stock_for_order(v_items_out);

    v_order_number := public.next_order_number();

    insert into public.orders (
      order_number, user_id, outlet_id, status, payment_status,
      payment_method, fulfillment, note,
      subtotal, delivery_fee, service_fee, total,
      client_request_id, checkout_payload_hash
    )
    values (
      v_order_number, v_user, v_outlet.id, 'confirmed', 'unpaid',
      p_payment_method, p_fulfillment, p_note,
      v_subtotal, v_delivery_fee, v_service_fee, v_total,
      p_client_request_id, v_payload_hash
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

    for v_reservation in
      select value from jsonb_array_elements(v_reservations)
    loop
      insert into public.order_stock_reservations (
        order_id, menu_id, stock_item_id, quantity
      )
      values (
        v_order_id,
        nullif(v_reservation ->> 'menu_id', '')::uuid,
        nullif(v_reservation ->> 'stock_item_id', '')::uuid,
        (v_reservation ->> 'quantity')::integer
      );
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
  exception
    when unique_violation then
      get stacked diagnostics v_constraint_name = constraint_name;
      if p_client_request_id is null
         or v_constraint_name <> 'orders_user_client_request_unique' then
        raise;
      end if;

      -- Kalah race unik: subtransaksi di atas sudah rollback, termasuk
      -- reservasi stok request ini. Pesanan pemenang adalah hasil final
      -- bila payload-nya sama; payload beda tetap konflik.
      select order_number, checkout_payload_hash
        into v_existing_number, v_existing_hash
      from public.orders
      where user_id = v_user
        and client_request_id = p_client_request_id;

      if v_existing_number is null then
        raise;
      end if;
      if v_existing_hash is distinct from v_payload_hash then
        raise exception 'checkout_idempotency_conflict'
          using errcode = 'P0001';
      end if;
      return v_existing_number;
  end;
end;
$$;

revoke all on function public.create_order(
  jsonb, public.fulfillment, public.payment_method, uuid, text, uuid
) from public, anon, authenticated;
grant execute on function public.create_order(
  jsonb, public.fulfillment, public.payment_method, uuid, text, uuid
) to authenticated;
