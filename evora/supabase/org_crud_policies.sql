-- Izinkan Super Admin melakukan INSERT dan DELETE langsung pada tabel organizations
-- serta pastikan riwayat organization_requests tidak menghalangi penghapusan organisasi.
-- Idempotent: aman dijalankan berulang di Supabase SQL Editor.

drop policy if exists o_ins_super on public.organizations;
create policy o_ins_super on public.organizations
  for insert to authenticated
  with check (is_super_admin());

drop policy if exists o_del_super on public.organizations;
create policy o_del_super on public.organizations
  for delete to authenticated
  using (is_super_admin());

alter table public.organization_requests
  drop constraint if exists organization_requests_organization_id_fkey;

alter table public.organization_requests
  add constraint organization_requests_organization_id_fkey
  foreign key (organization_id) references public.organizations(id) on delete set null;
