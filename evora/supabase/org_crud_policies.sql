-- Izinkan Super Admin melakukan INSERT dan DELETE langsung pada tabel organizations
-- Jalankan sekali di Supabase SQL Editor agar fitur Tambah & Hapus Organisasi aktif.

drop policy if exists o_ins_super on organizations;
create policy o_ins_super on organizations
  for insert to authenticated
  with check (is_super_admin());

drop policy if exists o_del_super on organizations;
create policy o_del_super on organizations
  for delete to authenticated
  using (is_super_admin());
