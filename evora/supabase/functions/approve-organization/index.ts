// Deploy: supabase functions deploy approve-organization
// Dipanggil super admin dari app: supabase.functions.invoke('approve-organization', body: {request_id, email, password?})
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const cors = { 'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type' }
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } })

function randomPassword(len = 12) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
  const a = crypto.getRandomValues(new Uint32Array(len))
  return Array.from(a, (n) => chars[n % chars.length]).join('')
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  const url = Deno.env.get('SUPABASE_URL')!
  const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!)
  const caller = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } })

  const { data: { user } } = await caller.auth.getUser()
  if (!user) return json({ error: 'Unauthorized' }, 401)
  const { data: me } = await admin.from('profiles').select('role').eq('id', user.id).single()
  if (me?.role !== 'super_admin') return json({ error: 'Hanya super admin' }, 403)

  const { request_id, email, password } = await req.json()
  if (!request_id || !email) return json({ error: 'request_id dan email wajib' }, 400)
  if (password && String(password).length < 8) return json({ error: 'Password minimal 8 karakter' }, 400)
  const pass = password || randomPassword()

  const { data: rq } = await admin.from('organization_requests').select('*')
    .eq('id', request_id).eq('status', 'pending').single()
  if (!rq) return json({ error: 'Pengajuan tidak ditemukan / sudah diproses' }, 404)

  // role di app_metadata -> tidak bisa dipalsukan client
  const emailLc = String(email).trim().toLowerCase()
  await admin.from('provisioned_accounts').upsert({ email: emailLc, role: 'admin' })
  const { data: created, error } = await admin.auth.admin.createUser({
    email: emailLc, password: pass, email_confirm: true,
    app_metadata: { role: 'admin' }, user_metadata: { full_name: rq.org_name } })
  await admin.from('provisioned_accounts').delete().eq('email', emailLc)
  if (error) return json({ error: error.message }, 400)

  const { data: org, error: oe } = await admin.from('organizations').insert({
    owner_id: created.user.id, name: rq.org_name, faculty: rq.faculty,
    leader_name: rq.leader_name, contact_phone: rq.contact_phone }).select().single()
  if (oe) { await admin.auth.admin.deleteUser(created.user.id); return json({ error: oe.message }, 400) }

  await admin.from('organization_requests').update({
    status: 'approved', organization_id: org.id, reviewed_by: user.id, reviewed_at: new Date().toISOString() })
    .eq('id', request_id)

  // Kredensial dikirim lewat notifikasi di app (password dihapus saat notifikasi dibuka)
  await admin.from('notifications').insert({
    user_id: rq.requester_id, type: 'org_approved', title: 'Pengajuan organisasi disetujui',
    body: `Akun penyelenggara untuk ${rq.org_name} sudah dibuat. Segera ganti password setelah login.`,
    data: { email, password: pass, organization_id: org.id } })

  return json({ ok: true, organization_id: org.id })
})
