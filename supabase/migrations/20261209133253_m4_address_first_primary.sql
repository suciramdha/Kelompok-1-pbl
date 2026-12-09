-- M4 — alamat pertama otomatis menjadi utama walau klien mengirim false.
-- Hanya berlaku untuk INSERT agar tidak bentrok dengan sub-update demote yang
-- dijalankan trigger yang sama saat UPDATE.

create or replace function public.enforce_single_primary_address()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if tg_op = 'INSERT'
     and not new.is_primary
     and not exists (
       select 1
       from public.addresses
       where user_id = new.user_id
         and is_primary
     ) then
    new.is_primary := true;
  end if;

  if new.is_primary then
    update public.addresses
    set is_primary = false
    where user_id = new.user_id
      and id <> new.id
      and is_primary;
  end if;

  return new;
end;
$$;
