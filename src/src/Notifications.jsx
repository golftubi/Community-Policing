import { useCallback, useEffect, useRef, useState } from 'react'
import { supabase } from './supabaseClient'
import { disablePush, enablePush, getDeviceState, sendTestPush, syncPushSubscription } from './push'
import InstallGuide from './InstallGuide'

function timeAgo(iso) {
  const s = Math.max(0, Math.floor((Date.now() - new Date(iso).getTime()) / 1000))
  if (s < 60) return 'just now'
  if (s < 3600) return `${Math.floor(s / 60)} min ago`
  if (s < 86400) return `${Math.floor(s / 3600)} h ago`
  return new Date(iso).toLocaleString()
}

// Fallback for devices that have NOT enabled push: show the OS notification while the app is alive.
// (Devices with push enabled get their OS notification from the server push instead, so nothing is doubled.)
async function showSystemNotification(n) {
  if (typeof Notification === 'undefined' || Notification.permission !== 'granted') return
  const options = {
    body: n.message,
    tag: n.id,
    icon: '/icons/icon-192.png',
    badge: '/icons/badge-96.png',
    vibrate: n.is_emergency_broadcast ? [300, 150, 300, 150, 300] : [200, 100, 200],
    requireInteraction: !!n.is_emergency_broadcast,
    data: { link: n.link || 'incidents' },
  }
  try {
    if ('serviceWorker' in navigator) {
      const reg = await Promise.race([
        navigator.serviceWorker.ready,
        new Promise((resolve) => setTimeout(() => resolve(null), 3000)),
      ])
      if (reg) {
        await reg.showNotification(n.title, options)
        return
      }
    }
    new Notification(n.title, options)
  } catch {
    /* in-app list still shows it */
  }
}

const UNSUPPORTED_TEXT = {
  'ios-install': 'On iPhone, push alerts work only from the Home Screen app. Add this app to your Home Screen (Safari → Share → Add to Home Screen), then open it from there.',
  'ios-version': 'Push alerts on iPhone need iOS 16.4 or later. Please update iOS.',
  unsupported: 'This browser does not support push alerts. Use Chrome on Android, or the Home Screen app on iPhone.',
}

export default function Notifications({ userId, onNavigate }) {
  const [items, setItems] = useState([])
  const [open, setOpen] = useState(false)
  const [device, setDevice] = useState({ support: { ok: false, reason: 'unsupported' }, permission: 'default', subscribed: false })
  const [busy, setBusy] = useState(false)
  const [pushMsg, setPushMsg] = useState('')
  const [showGuide, setShowGuide] = useState(false)
  const seen = useRef(new Set())
  const pushOn = useRef(false)

  const refreshDevice = useCallback(async () => {
    const state = await getDeviceState()
    pushOn.current = state.subscribed && state.permission === 'granted'
    setDevice(state)
  }, [])

  const load = useCallback(async () => {
    const { data } = await supabase
      .from('notification')
      .select('id, title, message, link, read, is_emergency_broadcast, created_at, user_id')
      .or(`user_id.eq.${userId},user_id.eq.all`)
      .order('created_at', { ascending: false })
      .limit(40)
    const rows = data || []
    const broadcastIds = rows.filter((n) => n.user_id === 'all').map((n) => n.id)
    let receiptIds = new Set()
    if (broadcastIds.length) {
      const { data: receipts } = await supabase
        .from('notification_read_receipt')
        .select('notification_id')
        .eq('user_id', userId)
        .in('notification_id', broadcastIds)
      receiptIds = new Set((receipts || []).map((r) => r.notification_id))
    }
    const visibleRows = rows.map((n) => ({
      ...n,
      read: n.user_id === 'all' ? receiptIds.has(n.id) : n.read,
    }))
    visibleRows.forEach((n) => seen.current.add(n.id))
    setItems(visibleRows)
  }, [userId])

  useEffect(() => {
    load()
    syncPushSubscription().then(refreshDevice)
    const channel = supabase
      .channel(`notif-${userId}`)
      .on(
        'postgres_changes',
        { event: 'INSERT', schema: 'public', table: 'notification' },
        (payload) => {
          const n = payload.new
          // Realtime is also authorized by notification-table RLS; retain an explicit client-side scope check.
          if (n.user_id !== userId && n.user_id !== 'all') return
          if (seen.current.has(n.id)) return
          seen.current.add(n.id)
          setItems((prev) => [n, ...prev].slice(0, 40))
          if (!pushOn.current) showSystemNotification(n)
        },
      )
      .subscribe()
    // If the phone slept and the socket dropped, catch up when the app comes back.
    const onVisible = () => { if (document.visibilityState === 'visible') { load(); refreshDevice() } }
    document.addEventListener('visibilitychange', onVisible)
    const onResync = (event) => { if (event.data && event.data.type === 'push-resync') syncPushSubscription().then(refreshDevice) }
    if ('serviceWorker' in navigator) navigator.serviceWorker.addEventListener('message', onResync)
    return () => {
      document.removeEventListener('visibilitychange', onVisible)
      if ('serviceWorker' in navigator) navigator.serviceWorker.removeEventListener('message', onResync)
      supabase.removeChannel(channel)
    }
  }, [userId, load, refreshDevice])

  const unread = items.filter((n) => !n.read).length

  async function markRead(ids) {
    if (!ids.length) return
    const selected = items.filter((n) => ids.includes(n.id))
    const personalIds = selected.filter((n) => n.user_id === userId).map((n) => n.id)
    const broadcastIds = selected.filter((n) => n.user_id === 'all').map((n) => n.id)
    setItems((prev) => prev.map((n) => (ids.includes(n.id) ? { ...n, read: true } : n)))

    const writes = []
    if (personalIds.length) {
      writes.push(
        supabase.from('notification')
          .update({ read: true })
          .eq('user_id', userId)
          .in('id', personalIds),
      )
    }
    if (broadcastIds.length) {
      writes.push(
        supabase.from('notification_read_receipt').upsert(
          broadcastIds.map((notification_id) => ({ notification_id, user_id: userId })),
          { onConflict: 'notification_id,user_id' },
        ),
      )
    }
    const results = await Promise.all(writes)
    if (results.some((result) => result.error)) await load()
  }

  function openItem(n) {
    markRead([n.id])
    setOpen(false)
    onNavigate?.(n.link || 'incidents')
  }

  async function onEnable() {
    setBusy(true); setPushMsg('')
    try {
      const result = await enablePush()
      if (!result.ok) {
        setPushMsg(
          result.reason === 'denied' ? 'Permission was blocked. Allow notifications for this app in your phone settings, then try again.'
          : result.reason === 'not-configured' ? 'Push is not configured on the server yet.'
          : result.reason === 'default' ? 'No choice was made. Tap Enable and then Allow.'
          : (UNSUPPORTED_TEXT[result.reason] || 'Push could not be enabled on this device.'),
        )
      } else {
        setPushMsg('Push alerts are on for this device.')
      }
    } catch (e) {
      setPushMsg(e.message || 'Push could not be enabled.')
    }
    await refreshDevice()
    setBusy(false)
  }

  async function onDisable() {
    setBusy(true); setPushMsg('')
    try { await disablePush(); setPushMsg('Push alerts turned off for this device.') } catch (e) { setPushMsg(e.message) }
    await refreshDevice()
    setBusy(false)
  }

  async function onTest() {
    setBusy(true); setPushMsg('')
    try {
      const devices = await sendTestPush()
      setPushMsg(devices > 0
        ? `Test sent to ${devices} registered device${devices === 1 ? '' : 's'}. It should arrive within a few seconds.`
        : 'No devices are registered for your account yet.')
    } catch (e) {
      setPushMsg(e.message)
    }
    setBusy(false)
  }

  const enabled = device.support.ok && device.subscribed && device.permission === 'granted'

  return (
    <div className="notif-bell">
      <button className="notif-bell-btn" onClick={() => setOpen((o) => !o)} aria-label="Alerts">
        🔔
        {unread > 0 && <span className="notif-badge">{unread > 9 ? '9+' : unread}</span>}
      </button>
      {open && (
        <div className="notif-panel">
          <div className="notif-panel-head">
            <h3>Alerts</h3>
            <button className="notif-link" onClick={() => markRead(items.filter((n) => !n.read).map((n) => n.id))}>
              Mark all read
            </button>
          </div>

          <div className="push-box">
            <div className="push-title">Push alerts on this device</div>
            {!device.support.ok && <div className="push-sub">{UNSUPPORTED_TEXT[device.support.reason]}</div>}
            {device.support.ok && device.permission === 'denied' && (
              <div className="push-sub">Notifications are blocked for this app. Allow them in your phone or browser settings, then reopen the app.</div>
            )}
            {device.support.ok && device.permission !== 'denied' && !enabled && (
              <>
                <div className="push-sub">Get alerts on this phone even when the app is closed.</div>
                <div className="push-actions"><button disabled={busy} onClick={onEnable}>{busy ? 'Working…' : 'Enable push alerts'}</button></div>
              </>
            )}
            {enabled && (
              <>
                <div className="push-ok">✅ On. Alerts arrive even when the app is closed.</div>
                <div className="push-actions">
                  <button disabled={busy} onClick={onTest}>Send test alert</button>
                  <button disabled={busy} className="push-secondary" onClick={onDisable}>Turn off</button>
                </div>
              </>
            )}
            {pushMsg && <div className="push-msg">{pushMsg}</div>}
            <button className="notif-link" onClick={() => setShowGuide(true)}>How to install on Android / iPhone</button>
          </div>

          <div className="notif-list">
            {items.length === 0 && <div className="notif-empty">No alerts yet.</div>}
            {items.map((n) => (
              <div
                key={n.id}
                className={`notif-item ${n.read ? '' : 'notif-item-unread'} ${n.is_emergency_broadcast ? 'notif-item-critical' : ''}`}
                onClick={() => openItem(n)}
              >
                <div className="notif-item-title">{n.title}</div>
                <div className="notif-item-msg">{n.message}</div>
                <div className="notif-item-time">{timeAgo(n.created_at)}</div>
              </div>
            ))}
          </div>
        </div>
      )}
      {showGuide && <InstallGuide onClose={() => setShowGuide(false)} />}
    </div>
  )
}
