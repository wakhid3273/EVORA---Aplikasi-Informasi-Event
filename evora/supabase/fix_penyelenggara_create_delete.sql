-- =====================================================================
-- EVORA - Migrasi Perbaikan Buat & Hapus Event (Penyelenggara / admin)
-- Idempotent: aman dijalankan berulang di Supabase SQL Editor.
-- =====================================================================

-- 1. Pastikan fungsi helper RLS tersedia & berizin execute untuk authenticated
create or replace function public.my_org_id() returns uuid
language sql stable security definer set search_path = public as
$$ select id from organizations where owner_id = auth.uid() and is_active $$;

grant execute on function public.my_org_id() to authenticated;
grant execute on function public.is_super_admin() to authenticated;

-- 2. Perbarui trigger guard_event:
--    - Memastikan INSERT oleh penyelenggara tidak bisa langsung mengisi deleted_at.
--    - Memastikan soft delete (UPDATE deleted_at) oleh penyelenggara hanya diizinkan
--      untuk event berstatus draft, rejected, atau cancelled (tidak boleh approved/pending).
--    - Super admin dan proses internal (auth.uid() is null) tetap bebas.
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

drop trigger if exists events_guard on public.events;
create trigger events_guard before insert or update on public.events
for each row execute function public.guard_event();

-- 3. Pastikan RLS & policy pada tabel events terpasang dengan benar
alter table public.events enable row level security;
grant select, insert, update, delete on public.events to authenticated;

drop policy if exists e_sel on public.events;
create policy e_sel on public.events for select to authenticated using (
  is_super_admin() or organization_id = my_org_id()
  or (approval = 'approved' and deleted_at is null)
);

drop policy if exists e_ins on public.events;
create policy e_ins on public.events for insert to authenticated
  with check (organization_id = my_org_id() and agreed_terms);

drop policy if exists e_upd on public.events;
create policy e_upd on public.events for update to authenticated
  using (organization_id = my_org_id() or is_super_admin())
  with check (organization_id = my_org_id() or is_super_admin());

drop policy if exists e_del on public.events;
create policy e_del on public.events for delete to authenticated
  using (is_super_admin());

-- 4. Pastikan RLS & policy pada tabel donation_details terpasang dengan benar
alter table public.donation_details enable row level security;
grant select, insert, update, delete on public.donation_details to authenticated;

drop policy if exists d_sel on public.donation_details;
create policy d_sel on public.donation_details for select to authenticated
  using (exists (select 1 from public.events e where e.id = event_id));

drop policy if exists d_wr on public.donation_details;
create policy d_wr on public.donation_details for all to authenticated
  using (exists (select 1 from public.events e where e.id = event_id and e.organization_id = my_org_id()))
  with check (exists (select 1 from public.events e where e.id = event_id and e.organization_id = my_org_id()));

-- 5. Pastikan bucket Storage (banners, qris, logos) dan policy-nya tersedia
insert into storage.buckets (id, name, public) values
  ('banners','banners',true), ('qris','qris',true), ('logos','logos',true)
on conflict (id) do update set public = excluded.public;

drop policy if exists "public read" on storage.objects;
create policy "public read" on storage.objects for select
  using (bucket_id in ('banners','qris','logos'));

drop policy if exists "upload own folder" on storage.objects;
create policy "upload own folder" on storage.objects for insert to authenticated
  with check (bucket_id in ('banners','qris','logos') and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "delete own folder" on storage.objects;
create policy "delete own folder" on storage.objects for delete to authenticated
  using (bucket_id in ('banners','qris','logos') and (storage.foldername(name))[1] = auth.uid()::text);
