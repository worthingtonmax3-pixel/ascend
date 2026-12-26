// Newest files when online, the saved copy when offline. It never sees the log.
const NAME = "ascend-1", FILES = ["./", "index.html", "style.css", "app.js", "logic.js", "hevy.js", "data.js", "foods.json", "manifest.json", "icon.png"];
self.addEventListener("install", e => { self.skipWaiting(); e.waitUntil(caches.open(NAME).then(c => c.addAll(FILES))); });
self.addEventListener("activate", e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith("ascend-") && k !== NAME).map(k => caches.delete(k)))).then(() => clients.claim())));
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET" || new URL(e.request.url).origin !== location.origin) return;
  const slow = new AbortController(), timer = setTimeout(() => slow.abort(), 4000);
  e.respondWith(fetch(e.request.url, { signal: slow.signal, cache: "no-cache" }).then(r => {
    if (r.ok) { const copy = r.clone(); e.waitUntil(caches.open(NAME).then(c => c.put(e.request, copy))); }
    return r;
  }).catch(async () => await caches.match(e.request, { ignoreSearch: true }) ?? Response.error()).finally(() => clearTimeout(timer)));
});
