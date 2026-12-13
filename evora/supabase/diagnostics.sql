-- =====================================================================
-- EVORA - Kueri Diagnostik (READ-ONLY)
-- Jalankan di Supabase SQL Editor untuk memeriksa penyebab masalah
-- Buat Event & Hapus Event di sisi Penyelenggara (role admin).
-- Semua kueri hanya SELECT dan tidak mengubah data.
-- =====================================================================

-- 1. Cek akun role 'admin' (penyelenggara) dan keterhubungannya ke organizations
select
  p.id as profile_id,
  p.email,
  p.role,
  o.id as org_id,
  o.name as org_name,
  o.owner_id,
  o.is_active,
  case
    when o.id is null then 'MASALAH: Akun admin belum punya organisasi (owner_id tidak cocok)'
    when not o.is_active then 'MASALAH: Organisasi nonaktif (is_active = false)'
    else 'OK: Terhubung ke organisasi aktif'
  end as status_koneksi
from public.profiles p
left join public.organizations o on o.owner_id = p.id
where p.role = 'admin'
order by p.email;

-- 2. Cek definisi fungsi helper RLS & trigger guard_event
select
  p.proname as function_name,
  p.prosecdef as is_security_definer,
  pg_get_functiondef(p.oid) as definition
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in ('my_org_id', 'is_super_admin', 'current_role_name', 'guard_event')
order by p.proname;

-- 3. Cek status RLS aktif pada tabel terkait
select
  c.relname as table_name,
  c.relrowsecurity as rls_enabled,
  c.relforcerowsecurity as rls_forced
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in ('profiles', 'organizations', 'events', 'donation_details')
order by c.relname;

-- 4. Cek daftar RLS policies pada events, donation_details, organizations
select
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual as using_expr,
  with_check as with_check_expr
from pg_policies
where schemaname = 'public'
  and tablename in ('events', 'donation_details', 'organizations')
order by tablename, cmd, policyname;

-- 5. Cek trigger yang aktif pada tabel events
select
  trigger_name,
  event_manipulation,
  action_timing,
  action_statement
from information_schema.triggers
where event_object_schema = 'public'
  and event_object_table = 'events'
order by trigger_name;

-- 6. Cek constraint CHECK pada tabel events dan donation_details
select
  tc.table_name,
  tc.constraint_name,
  tc.constraint_type,
  cc.check_clause
from information_schema.table_constraints tc
left join information_schema.check_constraints cc
  on cc.constraint_schema = tc.constraint_schema
  and cc.constraint_name = tc.constraint_name
where tc.table_schema = 'public'
  and tc.table_name in ('events', 'donation_details')
order by tc.table_name, tc.constraint_type, tc.constraint_name;

-- 7. Cek keberadaan bucket Storage (banners, qris, logos)
select id, name, public, created_at
from storage.buckets
where id in ('banners', 'qris', 'logos')
order by id;

-- 8. Cek RLS policies pada storage.objects
select
  policyname,
  permissive,
  roles,
  cmd,
  qual as using_expr,
  with_check as with_check_expr
from pg_policies
where schemaname = 'storage'
  and tablename = 'objects'
order by cmd, policyname;

-- 9. Cek contoh data events terakhir (status approval & deleted_at)
select
  e.id,
  e.organization_id,
  o.name as org_name,
  e.title,
  e.event_type,
  e.approval,
  e.agreed_terms,
  e.deleted_at,
  e.created_at
from public.events e
left join public.organizations o on o.id = e.organization_id
order by e.created_at desc
limit 20;
