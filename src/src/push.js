import { supabase } from './supabaseClient'

// ---------- platform / capability detection ----------
export function platformInfo() {
  const ua = navigator.userAgent || ''
  const ios = /iPad|iPhone|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
  const android = /Android/i.test(ua)
  const standalone = (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) || navigator.standalone === true
  return { ios, android, standalone, platform: ios ? 'ios' : android ? 'android' : 'desktop' }
}

// reason: 'ios-install' (Safari tab: must be added to the Home Screen first), 'ios-version' (needs iOS 16.4+), 'unsupported'
export function pushSupport() {
  const { ios, standalone } = platformInfo()
  const ok = 'serviceWorker' in navigator && 'PushManager' in window && typeof Notification !== 'undefined'
  if (ok) return { ok: true }
  if (ios && !standalone) return { ok: false, reason: 'ios-install' }
  if (ios) return { ok: false, reason: 'ios-version' }
  return { ok: false, reason: 'unsupported' }
}

// ---------- install prompt (Android Chrome) ----------
let deferredInstall = null
if (typeof window !== 'undefined') {
  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault()
    deferredInstall = e
    window.dispatchEvent(new Event('cp-install-available'))
  })
  window.addEventListener('appinstalled', () => { deferredInstall = null })
}
export const canPromptInstall = () => !!deferredInstall
export async function promptInstall() {
  if (!deferredInstall) return false
  deferredInstall.prompt()
  const choice = await deferredInstall.userChoice
  deferredInstall = null
  return choice.outcome === 'accepted'
}

// ---------- helpers ----------
function keyToBytes(base64url) {
  const pad = '='.repeat((4 - (base64url.length % 4)) % 4)
  const raw = atob((base64url + pad).replace(/-/g, '+').replace(/_/g, '/'))
  return Uint8Array.from(raw, (c) => c.charCodeAt(0))
}

function sameKey(sub, bytes) {
  const current = sub.options && sub.options.applicationServerKey
  if (!current) return false
  const a = new Uint8Array(current)
  if (a.length !== bytes.length) return false
  return a.every((v, i) => v === bytes[i])
}

async function readyRegistration() {
  return Promise.race([
    navigator.serviceWorker.ready,
    new Promise((_, reject) => setTimeout(() => reject(new Error('The app is still starting. Reload the page and try again.')), 8000)),
  ])
}

async function registerOnServer(sub) {
  const json = sub.toJSON()
  const { error } = await supabase.rpc('upsert_push_subscription', {
    p_endpoint: json.endpoint,
    p_p256dh: json.keys && json.keys.p256dh,
    p_auth: json.keys && json.keys.auth,
    p_platform: platformInfo().platform,
    p_user_agent: navigator.userAgent,
  })
  if (error) throw new Error(error.message)
}

async function currentSubscription() {
  const reg = await readyRegistration()
  return { reg, sub: await reg.pushManager.getSubscription() }
}

// ---------- public API ----------
export async function getDeviceState() {
  const support = pushSupport()
  if (!support.ok) return { support, permission: typeof Notification === 'undefined' ? 'unsupported' : Notification.permission, subscribed: false }
  let subscribed = false
  try { subscribed = !!(await currentSubscription()).sub } catch { /* service worker not ready */ }
  return { support, permission: Notification.permission, subscribed }
}

// Must be called from a tap/click (iOS and Android both require a user gesture for the permission prompt).
export async function enablePush() {
  const support = pushSupport()
  if (!support.ok) return { ok: false, reason: support.reason }
  const permission = await Notification.requestPermission()
  if (permission !== 'granted') return { ok: false, reason: permission }

  const { data: publicKey, error } = await supabase.rpc('get_push_public_key')
  if (error || !publicKey) return { ok: false, reason: 'not-configured' }
  const keyBytes = keyToBytes(publicKey)

  const { reg, sub: existing } = await currentSubscription()
  let sub = existing
  if (sub && !sameKey(sub, keyBytes)) { await sub.unsubscribe(); sub = null }   // server key changed
  if (!sub) sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: keyBytes })
  await registerOnServer(sub)
  return { ok: true }
}

export async function disablePush() {
  const { sub } = await currentSubscription()
  if (sub) {
    await supabase.rpc('remove_push_subscription', { p_endpoint: sub.endpoint })
    await sub.unsubscribe()
  }
  return { ok: true }
}

// Run after every sign-in: keeps the server's record of this device current (ownership, renewed endpoints).
export async function syncPushSubscription() {
  try {
    if (!pushSupport().ok || Notification.permission !== 'granted') return
    const { data: publicKey } = await supabase.rpc('get_push_public_key')
    if (!publicKey) return
    const keyBytes = keyToBytes(publicKey)
    const { reg, sub: existing } = await currentSubscription()
    let sub = existing
    if (sub && !sameKey(sub, keyBytes)) { await sub.unsubscribe(); sub = null }
    if (!sub) sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: keyBytes })
    await registerOnServer(sub)
  } catch { /* best effort: the bell keeps working regardless */ }
}

// On sign-out the device stops receiving this user's alerts (the browser keeps its subscription for the next sign-in).
export async function releaseThisDevice() {
  try {
    if (!pushSupport().ok) return
    const { sub } = await currentSubscription()
    if (sub) await supabase.rpc('remove_push_subscription', { p_endpoint: sub.endpoint })
  } catch { /* ignore */ }
}

export async function sendTestPush() {
  const { data, error } = await supabase.rpc('send_test_push')
  if (error) throw new Error(error.message)
  return data   // number of registered devices the test was sent to
}
