-- M4 — cart_lines menyertakan slug opsi/grup dan created_at.
-- Slug dipakai klien untuk hidrasi pilihan saat mengedit item keranjang;
-- created_at menjaga urutan baris stabil.

-- Kolom baru tidak bisa ditambah lewat create or replace view.
drop view if exists public.cart_lines;

create view public.cart_lines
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
  ci.created_at,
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
             'option_id', cio.option_id,
             'option_slug', o.slug::text,
             'group_slug', og.slug::text,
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
