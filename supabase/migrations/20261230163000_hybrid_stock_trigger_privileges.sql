-- Trigger-only helpers must not be callable via the API; revokes re-assert that idempotently.
revoke all on function public.touch_stock_item_updated_at() from public, anon, authenticated;
revoke all on function public.release_stock_on_order_cancel() from public, anon, authenticated;
revoke all on function public.reserve_stock_for_order(jsonb) from public, anon, authenticated;
revoke all on function public.checkout_quote_internal(uuid, jsonb, public.fulfillment, uuid) from public, anon, authenticated;
