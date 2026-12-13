-- =====================================================================
-- EVORA - Schema, RLS, triggers. Jalankan di Supabase SQL Editor.
-- =====================================================================
create extension if not exists pgcrypto;

create type user_role       as enum ('user','admin','super_admin');
create type event_category  as enum ('info','donation','registration');
-- info = boleh ikut/tidak, donation = donasi, registration = wajib daftar
create type approval_status as enum ('draft','pending','approved','rejected','cancelled');
create type request_status  as enum ('pending','approved','rejected');

-- ---------- PROFILES ----------
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  email text not null unique,
  full_name text,
  phone text,
  avatar_url text,
  role user_role not null default 'user',
  must_change_password boolean not null default false,
  created_at timestamptz not null default now()
);

-- Helper role (security definer supaya tidak rekursif di RLS)
create or replace function public.current_role_name() returns user_role
language sql stable security definer set search_path = public as
$$ select role from profiles where id = auth.uid() $$;

create or replace function public.is_super_admin() returns boolean
language sql stable security definer set search_path = public as
$$ select coalesce((select role = 'super_admin' from profiles where id = auth.uid()), false) $$;

-- ---------- ORGANIZATIONS ----------
create table organizations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid unique references profiles(id) on delete set null, -- akun admin bersama
  name text not null,
  faculty text not null,
  leader_name text not null,
  contact_phone text not null,
  description text,
  logo_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create or replace function public.my_org_id() returns uuid
language sql stable security definer set search_path = public as
$$ select id from organizations where owner_id = auth.uid() and is_active $$;

create table organization_requests (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references profiles(id) on delete cascade,
  org_name text not null,
  faculty text not null,
  leader_name text not null,
  contact_phone text not null,
  status request_status not null default 'pending',
  reject_reason text,
  organization_id uuid references organizations(id) on delete set null,
  reviewed_by uuid references profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

-- ---------- EVENTS ----------
create table events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references organizations(id),
  title text not null,
  pic_name text not null,
  pic_phone text not null,
  description text not null,
  start_at timestamptz not null,
  end_at timestamptz not null,
  event_type event_category not null,
  location_type text not null default 'offline' check (location_type in ('offline','online')),
  location text,
  meeting_url text,
  banner_url text,
  quota int check (quota is null or quota > 0),
  registration_deadline timestamptz,
  approval approval_status not null default 'draft',
  reject_reason text,
  reviewed_by uuid references profiles(id),
  reviewed_at timestamptz,
  agreed_terms boolean not null default false,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_at > start_at)
);
create index on events (approval, start_at);
create index on events using gin (to_tsvector('simple', title || ' ' || description));

create table donation_details (
  event_id uuid primary key references events(id) on delete cascade,
  recipient_name text not null,
  bank_name text,
  account_number text,
  account_holder text,
  qris_url text,
  target_amount numeric(14,0),
  deadline timestamptz,
  purpose text,
  transparency_note text,
  check (account_number is not null or qris_url is not null)
);

-- Status waktu dihitung otomatis, bukan disimpan
create view events_view with (security_invoker = true) as
select e.*, o.name as org_name, o.faculty as org_faculty, o.logo_url as org_logo,
  case when now() < e.start_at then 'upcoming'
       when now() <= e.end_at  then 'ongoing'
       else 'finished' end as time_status
from events e join organizations o on o.id = e.organization_id;

-- ---------- INTERAKSI USER ----------
create table bookmarks (
  user_id  uuid references profiles(id) on delete cascade,
  event_id uuid references events(id)   on delete cascade,
  created_at timestamptz default now(),
  primary key (user_id, event_id)
);

-- kind: 'interested' (event info/umum) atau 'registered' (event wajib daftar)
create table event_participants (
  event_id uuid references events(id)   on delete cascade,
  user_id  uuid references profiles(id) on delete cascade,
  kind text not null check (kind in ('interested','registered')),
  reminder_enabled boolean not null default false,
  created_at timestamptz default now(),
  primary key (event_id, user_id)
);

create table comments (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references events(id) on delete cascade,
  user_id  uuid not null references profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 500),
  deleted_at timestamptz,
  created_at timestamptz not null default now()
);

create table reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references profiles(id) on delete cascade,
  event_id uuid references events(id) on delete cascade,
  comment_id uuid references comments(id) on delete cascade,
  reason text not null,
  status text not null default 'open' check (status in ('open','resolved')),
  created_at timestamptz default now(),
  check (event_id is not null or comment_id is not null)
);

create table notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  type text not null,            -- org_approved, org_rejected, event_approved, event_rejected, ...
  title text not null,
  body text,
  data jsonb not null default '{}',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

-- View aman untuk nama komentator
create view public_profiles as select id, full_name, avatar_url from profiles;
grant select on public_profiles to authenticated;

-- ---------- TRIGGER: profil baru + VALIDASI DOMAIN DI SERVER ----------
-- Role hanya dibaca dari raw_app_meta_data (tidak bisa diisi client).
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare r user_role := coalesce((new.raw_app_meta_data->>'role')::user_role, 'user');
begin
  if r = 'user' and lower(new.email) !~ '@(mhs\.)?unsoed\.ac\.id$' then
    raise exception 'Hanya email Unsoed (@mhs.unsoed.ac.id / @unsoed.ac.id) yang diizinkan';
  end if;
  insert into profiles (id, email, full_name, role, must_change_password)
  values (new.id, lower(new.email),
          coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
          r, r = 'admin');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

-- Sinkron email jika diubah admin/penyelenggara
create or replace function public.sync_email() returns trigger
language plpgsql security definer set search_path = public as $$
begin update profiles set email = lower(new.email) where id = new.id; return new; end $$;
create trigger on_auth_user_email_changed after update of email on auth.users
for each row execute function public.sync_email();

-- ---------- TRIGGER: kontrol alur approval event ----------
create or replace function public.guard_event() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.updated_at := now();
  if is_super_admin() or auth.uid() is null then return new; end if;
  if tg_op = 'INSERT' then
    if new.approval not in ('draft','pending') then raise exception 'Status awal tidak valid'; end if;
    new.reviewed_by := null; new.reviewed_at := null; new.reject_reason := null;
    new.deleted_at := null;
    return new;
  end if;
  -- UPDATE oleh penyelenggara
  new.reviewed_by := old.reviewed_by; new.reviewed_at := old.reviewed_at;
  new.organization_id := old.organization_id;
  if new.approval <> old.approval then
    if not ( (old.approval in ('draft','rejected') and new.approval = 'pending')
          or (old.approval in ('approved','pending') and new.approval = 'cancelled') ) then
      raise exception 'Perubahan status % -> % tidak diizinkan', old.approval, new.approval;
    end if;
  end if;
  if new.deleted_at is not null and old.deleted_at is null then
    if old.approval not in ('draft','rejected','cancelled') then
      raise exception 'Event berstatus % tidak dapat dihapus', old.approval;
    end if;
  end if;
  return new;
end $$;
create trigger events_guard before insert or update on events
for each row execute function public.guard_event();

-- ---------- RPC super admin ----------
create or replace function public.review_event(p_event uuid, p_approve boolean, p_reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare ev events; owner uuid;
begin
  if not is_super_admin() then raise exception 'Hanya super admin'; end if;
  update events set approval = case when p_approve then 'approved' else 'rejected' end::approval_status,
         reject_reason = case when p_approve then null else p_reason end,
         reviewed_by = auth.uid(), reviewed_at = now()
  where id = p_event and approval = 'pending' returning * into ev;
  if ev.id is null then raise exception 'Event tidak ditemukan / bukan status pending'; end if;
  select owner_id into owner from organizations where id = ev.organization_id;
  insert into notifications (user_id, type, title, body, data)
  values (owner, case when p_approve then 'event_approved' else 'event_rejected' end,
          case when p_approve then 'Event disetujui' else 'Event ditolak' end,
          case when p_approve then ev.title || ' sudah tayang.' else ev.title || coalesce(' - alasan: ' || p_reason, '') end,
          jsonb_build_object('event_id', ev.id));
end $$;

create or replace function public.reject_org_request(p_request uuid, p_reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare rq organization_requests;
begin
  if not is_super_admin() then raise exception 'Hanya super admin'; end if;
  update organization_requests set status='rejected', reject_reason=p_reason,
         reviewed_by=auth.uid(), reviewed_at=now()
  where id = p_request and status='pending' returning * into rq;
  if rq.id is null then raise exception 'Pengajuan tidak ditemukan / sudah diproses'; end if;
  insert into notifications (user_id, type, title, body, data)
  values (rq.requester_id, 'org_rejected', 'Pengajuan organisasi ditolak',
          rq.org_name || coalesce(' - alasan: ' || p_reason, ''), jsonb_build_object('request_id', rq.id));
end $$;

-- Baca notifikasi: password sementara dihapus dari DB setelah dibuka pertama kali
create or replace function public.mark_notification_read(p_id uuid)
returns void language sql security definer set search_path = public as $$
  update notifications set read_at = coalesce(read_at, now()), data = data - 'password'
  where id = p_id and user_id = auth.uid();
$$;

-- ---------- ROW LEVEL SECURITY ----------
alter table profiles enable row level security;
alter table organizations enable row level security;
alter table organization_requests enable row level security;
alter table events enable row level security;
alter table donation_details enable row level security;
alter table bookmarks enable row level security;
alter table event_participants enable row level security;
alter table comments enable row level security;
alter table reports enable row level security;
alter table notifications enable row level security;

-- profiles
create policy p_sel on profiles for select to authenticated using (id = auth.uid() or is_super_admin());
create policy p_upd on profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
revoke update on profiles from authenticated;
grant update (full_name, phone, avatar_url, must_change_password) on profiles to authenticated;

-- organizations
create policy o_sel on organizations for select to authenticated using (is_active or is_super_admin() or owner_id = auth.uid());
create policy o_upd on organizations for update to authenticated
  using (owner_id = auth.uid() or is_super_admin()) with check (owner_id = auth.uid() or is_super_admin());
create policy o_ins_super on organizations for insert to authenticated with check (is_super_admin());
create policy o_del_super on organizations for delete to authenticated using (is_super_admin());
-- insert juga dapat dilakukan Edge Function (service role)

-- organization_requests
create policy r_ins on organization_requests for insert to authenticated
  with check (requester_id = auth.uid() and status = 'pending' and current_role_name() = 'user');
create policy r_sel on organization_requests for select to authenticated using (requester_id = auth.uid() or is_super_admin());

-- events
create policy e_sel on events for select to authenticated using (
  is_super_admin() or organization_id = my_org_id()
  or (approval = 'approved' and deleted_at is null));
create policy e_ins on events for insert to authenticated
  with check (organization_id = my_org_id() and agreed_terms);
create policy e_upd on events for update to authenticated
  using (organization_id = my_org_id() or is_super_admin())
  with check (organization_id = my_org_id() or is_super_admin());
create policy e_del on events for delete to authenticated using (is_super_admin());

-- donation_details (mengikuti visibilitas event)
create policy d_sel on donation_details for select to authenticated
  using (exists (select 1 from events e where e.id = event_id));
create policy d_wr on donation_details for all to authenticated
  using (exists (select 1 from events e where e.id = event_id and e.organization_id = my_org_id()))
  with check (exists (select 1 from events e where e.id = event_id and e.organization_id = my_org_id()));

-- bookmarks
create policy b_all on bookmarks for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- participants
create policy pa_user on event_participants for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and current_role_name() = 'user'
              and exists (select 1 from events e where e.id = event_id and e.approval = 'approved'));
create policy pa_admin on event_participants for select to authenticated
  using (is_super_admin() or exists (select 1 from events e where e.id = event_id and e.organization_id = my_org_id()));

-- comments
create policy c_sel on comments for select to authenticated
  using (deleted_at is null and exists (select 1 from events e where e.id = event_id) or is_super_admin());
create policy c_ins on comments for insert to authenticated
  with check (user_id = auth.uid() and exists (select 1 from events e where e.id = event_id and e.approval = 'approved'));
create policy c_upd on comments for update to authenticated
  using (user_id = auth.uid() or is_super_admin());

-- reports
create policy rp_ins on reports for insert to authenticated with check (reporter_id = auth.uid());
create policy rp_sel on reports for select to authenticated using (is_super_admin());
create policy rp_upd on reports for update to authenticated using (is_super_admin());

-- notifications (insert hanya via fungsi security definer / service role)
create policy n_sel on notifications for select to authenticated using (user_id = auth.uid());

-- ---------- STORAGE ----------
insert into storage.buckets (id, name, public) values
  ('banners','banners',true), ('qris','qris',true), ('logos','logos',true)
on conflict do nothing;
create policy "public read" on storage.objects for select using (bucket_id in ('banners','qris','logos'));
create policy "upload own folder" on storage.objects for insert to authenticated
  with check (bucket_id in ('banners','qris','logos') and (storage.foldername(name))[1] = auth.uid()::text);
create policy "delete own folder" on storage.objects for delete to authenticated
  using (bucket_id in ('banners','qris','logos') and (storage.foldername(name))[1] = auth.uid()::text);

-- =====================================================================
-- TAMBAHAN (view, fungsi, trigger kuota)
-- =====================================================================
create view comments_view as
select c.id, c.event_id, c.user_id, c.body, c.created_at, p.full_name
from comments c
join profiles p on p.id = c.user_id
join events e on e.id = c.event_id
where c.deleted_at is null and e.approval = 'approved' and e.deleted_at is null;
grant select on comments_view to authenticated;

create view participants_view as
select ep.event_id, ep.user_id, ep.kind, ep.created_at, p.full_name, p.email
from event_participants ep
join profiles p on p.id = ep.user_id
join events e on e.id = ep.event_id
where is_super_admin() or e.organization_id = my_org_id();
grant select on participants_view to authenticated;

create or replace function public.event_participant_count(p_event uuid) returns int
language sql stable security definer set search_path = public as
$$ select count(*)::int from event_participants where event_id = p_event $$;

create or replace function public.guard_participant() returns trigger
language plpgsql security definer set search_path = public as $$
declare ev events; cnt int;
begin
  select * into ev from events where id = new.event_id;
  if ev.id is null or ev.approval <> 'approved' or ev.deleted_at is not null then
    raise exception 'Event tidak tersedia';
  end if;
  if ev.event_type = 'donation' then raise exception 'Event donasi tidak memerlukan pendaftaran'; end if;
  if new.kind <> (case when ev.event_type = 'registration' then 'registered' else 'interested' end) then
    raise exception 'Jenis partisipasi tidak sesuai dengan jenis event';
  end if;
  if tg_op = 'INSERT' and ev.event_type = 'registration' then
    if now() > coalesce(ev.registration_deadline, ev.start_at) then
      raise exception 'Pendaftaran sudah ditutup';
    end if;
    if ev.quota is not null then
      select count(*) into cnt from event_participants where event_id = new.event_id;
      if cnt >= ev.quota then raise exception 'Kuota peserta sudah penuh'; end if;
    end if;
  end if;
  return new;
end $$;
create trigger participants_guard before insert or update on event_participants
for each row execute function public.guard_participant();

-- ===== PERBAIKAN: daftar akun resmi (menggantikan handle_new_user di atas) =====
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

-- ===== PERBAIKAN 2: pendaftaran user bebas (menggantikan handle_new_user di atas) =====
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
