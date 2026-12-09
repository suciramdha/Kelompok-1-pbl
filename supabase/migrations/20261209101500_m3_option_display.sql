-- M3 — kolom tampilan katalog agar copy layar sama dengan desain.
-- Tag opsi dipakai bersama; override nama/deskripsi hanya berlaku per menu.

alter table public.options
  add column if not exists tag text;

alter table public.menu_options
  add column if not exists name_override text,
  add column if not exists description_override text;
