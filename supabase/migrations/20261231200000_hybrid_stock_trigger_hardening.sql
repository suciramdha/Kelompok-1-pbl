-- Defense-in-depth after 20261230163000: touch helper only calls now(), so pg_catalog suffices.
-- Revokes re-asserted idempotently so this stays safe regardless of migration order/redefinition.
alter function public.touch_stock_item_updated_at() security invoker;
alter function public.touch_stock_item_updated_at() set search_path = pg_catalog;
revoke all on function public.touch_stock_item_updated_at() from public, anon, authenticated;
revoke all on function public.release_stock_on_order_cancel() from public, anon, authenticated;
revoke all on function public.reserve_stock_for_order(jsonb) from public, anon, authenticated;
revoke all on function public.checkout_quote_internal(uuid, jsonb, public.fulfillment, uuid) from public, anon, authenticated;
