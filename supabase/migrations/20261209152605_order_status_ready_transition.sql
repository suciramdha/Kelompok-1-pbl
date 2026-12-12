-- confirmed -> cooking -> delivering -> completed
-- confirmed -> cancelled
-- cooking -> ready -> completed (pickup saja); cooking -> completed tetap sah untuk order lama
create or replace function public.validate_order_transition()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    if not (
      (old.status = 'confirmed' and new.status in ('cooking', 'cancelled'))
      or (old.status = 'cooking' and new.status in ('delivering', 'completed'))
      or (old.status = 'cooking' and new.status = 'ready' and old.fulfillment = 'pickup')
      or (old.status = 'ready' and new.status = 'completed')
      or (old.status = 'delivering' and new.status = 'completed')
    ) then
      raise exception 'invalid_order_transition: % -> %', old.status, new.status
        using errcode = 'P0001';
    end if;
  end if;

  return new;
end;
$$;

drop index if exists public.orders_active_status_idx;
create index orders_active_status_idx on public.orders (status)
  where status in ('confirmed', 'cooking', 'delivering', 'ready');
