-- Jalankan SEKALI di SQL Editor (aman diulang).
create table if not exists public.provisioned_accounts (
  email text primary key,
  role user_role not null,
  created_at timestamptz not null default now()
);
alter table public.provisioned_accounts enable row level security; -- tanpa policy = hanya server (service role)

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare r user_role; prov user_role;
begin
  select role into prov from provisioned_accounts where email = lower(new.email);
  if prov is not null then
    r := prov;
  elsif lower(new.email) ~ '@(mhs\.)?unsoed\.ac\.id$' then
    r := 'user';
  else
    raise exception 'Hanya email Unsoed (@mhs.unsoed.ac.id / @unsoed.ac.id) yang diizinkan';
  end if;
  insert into profiles (id, email, full_name, role, must_change_password)
  values (new.id, lower(new.email),
          coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
          r, r = 'admin');
  return new;
end $$;
