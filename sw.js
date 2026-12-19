const revision = "72a4c342474dda7bae86";
const assets = ["index.html", "index.js", "index.pck", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js", "library.css", "library.js", "hall.jpg", "manifest.webmanifest", "phone.css", "phone.js", "welcome.webp", "icon-180.png", "icon-192.png", "icon-512.png"];
const engineHash = "fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0";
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
      // A new game pack usually runs on the same 38 MB Godot engine.
      const engine = localURL('index.wasm');
      const pending = new Set(urls);
      for (const name of await caches.keys()) {
        if (!name.startsWith(prefix) || name === cacheName) continue;
        const old = await caches.open(name);
        const response = await old.match(engine);
        if (!response) continue;
        const bytes = await response.clone().arrayBuffer();
        const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
        if (Array.from(digest, n => n.toString(16).padStart(2, '0')).join('') === engineHash) {
          await cache.put(engine, response);
          pending.delete(engine);
          break;
        }
      }
      await cache.addAll([...pending].map(url => new Request(url, {cache: 'reload'})));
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
