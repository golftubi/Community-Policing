// Recovered read-only from original Supabase Edge Function: send-push
// Project ref: ckrcqevyxbvfzeirdbbv
// Function version: 3
// JWT verification: false
// Recovered: 2026-12-26
// Review before any staging deployment. Secrets are referenced through environment variables / database config and are not included here.

import { createClient } from 'npm:@supabase/supabase-js@2'
import webpush from 'npm:web-push@3.6.7'

// Server-side Web Push sender.
// Called only by the database trigger (private.push_dispatch) with a shared secret.
// The VAPID private key lives in public.push_config, which has no RLS policies, so only this
// function (service role) can read it. It is never returned, logged or sent to a client.

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  { auth: { persistSession: false } },
)

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
const MAX_FAILURES = 8

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

function b64u(bytes: Uint8Array): string {
  let s = ''
  for (const b of bytes) s += String.fromCharCode(b)
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false
  let r = 0
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i)
  return r === 0
}

// deno-lint-ignore no-explicit-any
async function loadConfig(): Promise<any> {
  const { data, error } = await admin.from('push_config').select('*').eq('id', 1).single()
  if (error) throw new Error('config unavailable')
  return data
}

// deno-lint-ignore no-explicit-any
async function ensureKeys(cfg: any) {
  if (cfg.vapid_public_key && cfg.vapid_private_key) return cfg
  const kp = await crypto.subtle.generateKey({ name: 'ECDSA', namedCurve: 'P-256' }, true, ['sign', 'verify'])
  const pub = new Uint8Array(await crypto.subtle.exportKey('raw', kp.publicKey)) // 65-byte uncompressed point
  const jwk = await crypto.subtle.exportKey('jwk', kp.privateKey) // jwk.d = 32-byte private scalar (base64url)
  // Only write if still empty, so two concurrent first calls cannot overwrite each other's key.
  await admin.from('push_config')
    .update({ vapid_public_key: b64u(pub), vapid_private_key: jwk.d })
    .eq('id', 1).is('vapid_private_key', null)
  return await loadConfig()
}

// Lock screens are visible to bystanders, so the payload is deliberately generic:
// no incident type, title, address, names or unit. Full details stay behind sign-in, in the app.
// deno-lint-ignore no-explicit-any
function buildPayload(n: any) {
  const urgent = n.is_emergency_broadcast === true || String(n.title ?? '').startsWith('🚨')
  if (n.type === 'System') {
    return { title: '🔔 Test alert', body: 'Push alerts are working on this device.', tag: n.id, link: n.link || 'incidents', urgent: false, nid: n.id }
  }
  if (n.type === 'Incident') {
    return {
      title: urgent ? '🚨 Urgent incident alert' : '🔔 Incident alert',
      body: 'Open Community Policing to view the details.',
      tag: n.id, link: n.link || 'incidents', urgent, nid: n.id,
    }
  }
  return { title: '🔔 New alert', body: 'Open Community Policing to view the details.', tag: n.id, link: n.link || 'incidents', urgent, nid: n.id }
}

async function sendNotifications(ids: string[]) {
  const cfg = await ensureKeys(await loadConfig())
  if (!cfg.enabled) return { skipped: 'push disabled' }
  webpush.setVapidDetails(cfg.vapid_subject, cfg.vapid_public_key, cfg.vapid_private_key)

  const { data: notes, error } = await admin
    .from('notification')
    .select('id, user_id, title, type, link, is_emergency_broadcast')
    .in('id', ids).eq('channel', 'Push').eq('delivery_status', 'Pending')
  if (error) throw new Error('could not load notifications')

  const summary = { notifications: notes?.length ?? 0, sent: 0, failed: 0, expired: 0, duplicates: 0, noDevice: 0 }

  for (const n of notes ?? []) {
    if (!UUID.test(String(n.user_id))) continue
    // Recipient validation: the notification row's owner must be a real user with a profile.
    const { data: profile } = await admin.from('profiles').select('id').eq('id', n.user_id).maybeSingle()
    if (!profile) continue

    const { data: subs } = await admin.from('push_subscription').select('id, endpoint, p256dh, auth, failure_count').eq('user_id', n.user_id)
    if (!subs || subs.length === 0) { summary.noDevice++; continue }

    const payload = buildPayload(n)
    const urgent = payload.urgent
    let delivered = 0
    let attempted = 0

    await Promise.all(subs.map(async (sub) => {
      // Duplicate guard: the unique (notification, device) row is inserted BEFORE sending.
      const { data: claimed } = await admin.from('push_delivery_log')
        .upsert({ notification_id: n.id, subscription_id: sub.id, user_id: n.user_id, status: 'queued', payload },
          { onConflict: 'notification_id,subscription_id', ignoreDuplicates: true })
        .select('id')
      if (!claimed || claimed.length === 0) { summary.duplicates++; return }
      const logId = claimed[0].id
      attempted++
      try {
        const res = await webpush.sendNotification(
          { endpoint: sub.endpoint, keys: { p256dh: sub.p256dh, auth: sub.auth } },
          JSON.stringify(payload),
          { TTL: urgent ? 4 * 3600 : 3600, urgency: urgent ? 'high' : 'normal' },
        )
        delivered++; summary.sent++
        await admin.from('push_delivery_log').update({ status: 'sent', http_status: res.statusCode }).eq('id', logId)
        await admin.from('push_subscription').update({ last_success_at: new Date().toISOString(), failure_count: 0, last_error: null }).eq('id', sub.id)
        // deno-lint-ignore no-explicit-any
      } catch (e: any) {
        const code: number | undefined = e?.statusCode
        const msg = String(e?.body ?? e?.message ?? 'send failed').slice(0, 200)
        if (code === 404 || code === 410) {
          // The push service says this device is gone: remove it.
          summary.expired++
          await admin.from('push_delivery_log').update({ status: 'expired', http_status: code, error: msg }).eq('id', logId)
          await admin.from('push_subscription').delete().eq('id', sub.id)
        } else {
          summary.failed++
          await admin.from('push_delivery_log').update({ status: 'failed', http_status: code ?? null, error: msg }).eq('id', logId)
          const failures = (sub.failure_count ?? 0) + 1
          if (failures >= MAX_FAILURES) await admin.from('push_subscription').delete().eq('id', sub.id)
          else await admin.from('push_subscription').update({ failure_count: failures, last_error: msg }).eq('id', sub.id)
        }
      }
    }))

    if (attempted > 0) {
      await admin.from('notification')
        .update({ delivery_status: delivered > 0 ? 'Sent' : 'Failed', sent_at: new Date().toISOString() })
        .eq('id', n.id)
    }
  }
  return summary
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'method not allowed' }, 405)
  try {
    const cfg = await loadConfig()
    const provided = req.headers.get('x-push-secret') ?? ''
    if (!safeEqual(provided, cfg.webhook_secret)) return json({ error: 'unauthorized' }, 401)

    const body = await req.json().catch(() => ({}))
    if (body.action === 'bootstrap') {
      const ready = await ensureKeys(cfg)
      return json({ ok: true, public_key: ready.vapid_public_key })
    }
    if (body.action === 'send') {
      const ids = Array.isArray(body.notification_ids) ? body.notification_ids.filter((x: unknown) => UUID.test(String(x))) : []
      if (ids.length === 0 || ids.length > 500) return json({ error: 'invalid notification_ids' }, 400)
      return json({ ok: true, ...(await sendNotifications(ids)) })
    }
    return json({ error: 'unknown action' }, 400)
  } catch (e) {
    console.error('send-push error:', String((e as Error)?.message ?? e).slice(0, 300))
    return json({ error: 'internal error' }, 500)
  }
})
