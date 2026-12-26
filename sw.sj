/* 5×5 Tracker service worker
   Stale-while-revalidate: serves the cached app instantly (works offline),
   then quietly fetches the newest version in the background so the NEXT
   launch always has the latest code.
   Bump the cache name when you intentionally want to force-refresh
   everyone instantly (normally unnecessary). */
const CACHE = "fivexfive-v1";
const ASSETS = ["./", "./index.html", "./manifest.webmanifest", "./icon.svg"];

self.addEventListener("install", (e) => {
  e.waitUntil(
    caches.open(CACHE)
      .then((c) => c.addAll(ASSETS))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) return; // never touch cross-origin traffic
  e.respondWith(
    caches.open(CACHE).then(async (c) => {
      const cached = await c.match(req, { ignoreSearch: true });
      const refresh = fetch(req)
        .then((res) => {
          if (res && res.ok) c.put(req, res.clone());
          return res;
        })
        .catch(() => cached); // offline: fall back to cache
      return cached || refresh;
    })
  );
});
