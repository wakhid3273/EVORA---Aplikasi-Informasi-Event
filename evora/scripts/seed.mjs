// Jalankan SEKALI dari laptop (jangan masukkan ke app Flutter!):
//   npm i @supabase/supabase-js
//   $env:SUPABASE_URL="..."; $env:SERVICE_ROLE_KEY="sb_secret_..."; $env:SUPER_PASSWORD="..."
//   node scripts/seed.mjs
import { createClient } from '@supabase/supabase-js'

const sb = createClient(process.env.SUPABASE_URL, process.env.SERVICE_ROLE_KEY)
const pw = process.env.SUPER_PASSWORD
if (!pw) throw new Error('Isi SUPER_PASSWORD')

// Daftarkan email dulu di provisioned_accounts, baru buat user, lalu hapus dari daftar.
async function create(email, role, name) {
  email = email.toLowerCase()
  const r1 = await sb.from('provisioned_accounts').upsert({ email, role })
  if (r1.error) return { error: r1.error }
  const res = await sb.auth.admin.createUser({
    email, password: pw, email_confirm: true,
    app_metadata: { role }, user_metadata: { full_name: name } })
  await sb.from('provisioned_accounts').delete().eq('email', email)
  return res
}

const supers = [
  ['wakhid@super.admin', 'Wakhid'], ['zahra@super.admin', 'Zahra'],
  ['rajendra@super.admin', 'Rajendra'], ['haydar@super.admin', 'Haydar'],
]
for (const [email, name] of supers) {
  const { error } = await create(email, 'super_admin', name)
  console.log(email, error ? 'GAGAL: ' + error.message : 'OK')
}

// Organisasi dummy (opsional)
const demo = [['hmif.ft@evora.demo', 'HMIF', 'Fakultas Teknik', 'Ketua HMIF', '081200000001']]
for (const [email, name, faculty, leader, phone] of demo) {
  const { data, error } = await create(email, 'admin', name)
  if (error) { console.log(email, 'GAGAL:', error.message); continue }
  const o = await sb.from('organizations').insert({ owner_id: data.user.id, name, faculty, leader_name: leader, contact_phone: phone })
  console.log(email, o.error ? 'GAGAL org: ' + o.error.message : 'OK')
}
