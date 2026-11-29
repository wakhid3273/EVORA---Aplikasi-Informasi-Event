-- Jalankan SEKALI di SQL Editor: pendaftaran user bebas (email apa pun).
-- Role admin/super_admin tetap hanya lewat provisioned_accounts (diisi server).
create table if not exists public.provisioned_accounts (
  email text primary key,
  role user_role not null,
  created_at timestamptz not null default now()
);
alter table public.provisioned_accounts enable row level security;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare r user_role;
begin
  select role into r from provisioned_accounts where email = lower(new.email);
  if r is null then r := 'user'; end if;
  insert into profiles (id, email, full_name, role, must_change_password)
  values (new.id, lower(new.email),
          coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
          r, r = 'admin');
  return new;
end $$;
