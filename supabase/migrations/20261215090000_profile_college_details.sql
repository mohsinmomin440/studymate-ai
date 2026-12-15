-- College details shown and edited on the Profile screen.
alter table public.profiles
  add column if not exists college text not null default '',
  add column if not exists course text not null default '',
  add column if not exists semester smallint check (semester between 1 and 12);
