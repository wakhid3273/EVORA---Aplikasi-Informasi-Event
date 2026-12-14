// Deploy: supabase functions deploy update-account
// Admin/super admin ganti email & password sendiri (tanpa konfirmasi email, karena email dummy).
// Super admin boleh reset password akun penyelenggara lain (kirim user_id).
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type'}
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } })

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  const url = Deno.env.get('SUPABASE_URL')!
  const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!)
  const caller = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } })

  const { data: { user } } = await caller.auth.getUser()
  if (!user) return json({ error: 'Unauthorized' }, 401)
  const { data: me } = await admin.from('profiles').select('role').eq('id', user.id).single()
  if (!me || !['admin', 'super_admin'].includes(me.role)) return json({ error: 'Tidak diizinkan' }, 403)

  const { user_id, email, password } = await req.json()
  let target = user.id
  if (user_id && user_id !== user.id) {
    if (me.role !== 'super_admin') return json({ error: 'Tidak diizinkan' }, 403)
    const { data: tp } = await admin.from('profiles').select('role').eq('id', user_id).single()
    if (tp?.role !== 'admin') return json({ error: 'Hanya akun penyelenggara yang bisa direset' }, 403)
    target = user_id
  }

  const attrs: Record<string, unknown> = {}
  if (email) { attrs.email = String(email).trim().toLowerCase(); attrs.email_confirm = true }
  if (password) {
    if (String(password).length < 8) return json({ error: 'Password minimal 8 karakter' }, 400)
    attrs.password = password
  }
  if (!Object.keys(attrs).length) return json({ error: 'Tidak ada perubahan' }, 400)

  const { error } = await admin.auth.admin.updateUserById(target, attrs)
  if (error) return json({ error: error.message }, 400)
  if (password) {
    // reset oleh super admin -> wajib ganti lagi; ganti sendiri -> selesai
    await admin.from('profiles').update({ must_change_password: target !== user.id }).eq('id', target)
  }
  return json({ ok: true })
})
