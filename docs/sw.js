/* DawaTime PWA service worker — offline app shell + notification actions.
   100% local: no push server, no network calls beyond caching own files. */
const CACHE = "dawatime-pwa-v1";
const SHELL = ["./", "index.html", "manifest.webmanifest", "icon.svg"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (e) => {
  if (e.request.method !== "GET") return;
  e.respondWith(
    caches.match(e.request, { ignoreSearch: true }).then((hit) => {
      const net = fetch(e.request).then((res) => {
        if (res && res.ok && new URL(e.request.url).origin === self.location.origin) {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put(e.request, copy));
        }
        return res;
      }).catch(() => hit);
      return hit || net;
    })
  );
});

/* Notification actions: Pris / Reporter / Sauter.
   If a window is open, message it (it owns localStorage + stock logic).
   If not, open the app with ?action=&key= and it applies on boot.
   The app re-checks intake status, so a stale action can never
   decrement stock twice (Android v11 snooze-ghost lesson). */
self.addEventListener("notificationclick", (e) => {
  e.notification.close();
  const action = e.action || "";
  const key = (e.notification.data && e.notification.data.key) || "";
  e.waitUntil((async () => {
    const clients = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
    if (clients.length) {
      const client = clients[0];
      if (action && key) client.postMessage({ type: "notif-action", action, key });
      if ("focus" in client) await client.focus();
    } else {
      const url = action && key
        ? "./index.html?action=" + encodeURIComponent(action) + "&key=" + encodeURIComponent(key)
        : "./index.html";
      await self.clients.openWindow(url);
    }
  })());
});
