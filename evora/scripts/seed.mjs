// Jalankan SEKALI dari laptop (jangan masukkan ke app Flutter!):
//   npm i @supabase/supabase-js
//   SUPABASE_URL=... SERVICE_ROLE_KEY=... SUPER_PASSWORD='ganti-ini' node scripts/seed.mjs
import { createClient } from '@supabase/supabase-js'

const sb = createClient(process.env.SUPABASE_URL, process.env.SERVICE_ROLE_KEY)
const pw = process.env.SUPER_PASSWORD
if (!pw) throw new Error('Isi SUPER_PASSWORD')

const supers = [
  ['wakhid@super.admin', 'Wakhid'], ['zahra@super.admin', 'Zahra'],
  ['rajendra@super.admin', 'Rajendra'], ['haydar@super.admin', 'Haydar'],
]
for (const [email, name] of supers) {
  const { error } = await sb.auth.admin.createUser({
    email, password: pw, email_confirm: true,
    app_metadata: { role: 'super_admin' }, user_metadata: { full_name: name } })
  console.log(email, error ? 'GAGAL: ' + error.message : 'OK')
}

// Contoh akun organisasi dummy (opsional)
const demo = [['hmif.ft@evora.demo', 'HMIF', 'Fakultas Teknik', 'Ketua HMIF', '081200000001']]
for (const [email, name, faculty, leader, phone] of demo) {
  const { data, error } = await sb.auth.admin.createUser({
    email, password: pw, email_confirm: true,
    app_metadata: { role: 'admin' }, user_metadata: { full_name: name } })
  if (error) { console.log(email, 'GAGAL:', error.message); continue }
  await sb.from('organizations').insert({ owner_id: data.user.id, name, faculty, leader_name: leader, contact_phone: phone })
  console.log(email, 'OK')
}
