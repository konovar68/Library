const revision = "39d5e57036a26910cc6d";
const assets = ["index.html", "index.js", "index.pck", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js", "library.css", "library.js", "hall.jpg", "manifest.webmanifest", "phone.css", "phone.js", "welcome.webp", "icon-180.png", "icon-192.png", "icon-512.png"];
// The builder prefixes this file with the content revision and the asset list.
const prefix = 'between-shelves:' + self.registration.scope + ':';
const cacheName = prefix + revision;
const localURL = path => new URL(path, self.registration.scope).href;
const urls = new Set(assets.map(localURL));

self.addEventListener('install', event => {
  // Leave the previous version intact until every new file is available.
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    try {
      await cache.addAll([...urls].map(url => new Request(url, {cache: 'reload'})));
    } catch (error) {
      await caches.delete(cacheName);
      throw error;
    }
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    await self.clients.claim();
    for (const name of await caches.keys()) {
      if (name.startsWith(prefix) && name !== cacheName) await caches.delete(name);
    }
  })());
});

self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (event.request.mode === 'navigate') url.search = '';
  const src = url.href === self.registration.scope ? localURL('index.html') : url.href;
  if (!urls.has(src)) return;
  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    return await cache.match(src) || fetch(event.request);
  })());
});
