// Community Policing service worker (v3): standards-based Web Push + notification click deep links.
// Deliberately does no caching, so a new deployment is always picked up immediately.
self.addEventListener('install', () => self.skipWaiting())
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()))

// Pass-through fetch handler for page navigations (no caching). Some Chrome versions only offer
// "Install app" (a real installed app) instead of a plain home-screen shortcut when the service
// worker has a fetch handler. If the network is down, show a short offline page instead of an error.
self.addEventListener('fetch', (event) => {
  if (event.request.mode !== 'navigate') return
  event.respondWith(
    fetch(event.request).catch(() => new Response(
      '<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><title>Offline</title>' +
      '<body style="font-family:system-ui;background:#0F1A2B;color:#E9ECF1;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;text-align:center;padding:24px">' +
      '<div><h2>You are offline</h2><p>Community Policing needs a connection. Reconnect and reopen the app.</p></div>',
      { status: 503, headers: { 'Content-Type': 'text/html; charset=utf-8' } },
    )),
  )
})

// Every push MUST show a notification: iOS (WebKit) revokes subscriptions that receive silent pushes.
// Payloads are generic by design (no incident details); full details are shown only after sign-in, in the app.
self.addEventListener('push', (event) => {
  let data = {}
  try { data = event.data ? event.data.json() : {} } catch { data = {} }
  event.waitUntil(
    self.registration.showNotification(data.title || 'Community Policing', {
      body: data.body || 'Open Community Policing to view the details.',
      icon: '/icons/icon-192.png',
      badge: '/icons/badge-96.png',
      tag: data.tag || 'cp-alert',          // same tag replaces instead of stacking duplicates
      renotify: false,
      vibrate: data.urgent ? [300, 150, 300, 150, 300] : [200, 100, 200],
      requireInteraction: !!data.urgent,
      data: { link: data.link || 'incidents', nid: data.nid || null },
    }),
  )
})

// Tap on a notification: focus the open app and navigate, or launch it straight to the right screen.
self.addEventListener('notificationclick', (event) => {
  event.notification.close()
  const link = (event.notification.data && event.notification.data.link) || 'incidents'
  event.waitUntil((async () => {
    const list = await self.clients.matchAll({ type: 'window', includeUncontrolled: true })
    for (const client of list) {
      if (new URL(client.url).origin === self.location.origin) {
        client.postMessage({ type: 'navigate', link })
        return client.focus()
      }
    }
    return self.clients.openWindow('/?view=' + encodeURIComponent(link))
  })())
})

// The browser rotated or expired this device's subscription: renew it and ask the app to re-sync with the server.
self.addEventListener('pushsubscriptionchange', (event) => {
  event.waitUntil((async () => {
    try {
      const old = event.oldSubscription
      if (old && old.options && old.options.applicationServerKey) {
        await self.registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: old.options.applicationServerKey })
      }
    } catch { /* the app re-subscribes on next open */ }
    const list = await self.clients.matchAll({ type: 'window', includeUncontrolled: true })
    list.forEach((c) => c.postMessage({ type: 'push-resync' }))
  })())
})
