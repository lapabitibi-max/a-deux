// Service worker d'À deux : garde l'app en cache pour qu'elle s'ouvre même sans Internet.
// La liste des fichiers et la version sont écrites par scripts/build.mjs.
const VERSION = "f6055359393c";
const FILES = ["./","assets/app-5IGSZ7XG.js","assets/app-be2fdf82.css","assets/chunk-I2VMZ66R.js","assets/firebase-UBQPCXUS.js","fonts/inter.woff2","fonts/manrope.woff2","icons/apple-touch-icon.png","icons/icon-192.png","icons/icon-512.png","icons/icon-maskable-512.png","icons/icon.svg","manifest.webmanifest"];
const CACHE = `a-deux-${VERSION}`;

self.addEventListener("install", e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting()));
});
self.addEventListener("activate", e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith("a-deux-") && k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener("fetch", e => {
  const req = e.request, url = new URL(req.url);
  if(req.method !== "GET" || url.origin !== location.origin) return; // Firebase passe directement au réseau
  if(req.mode === "navigate"){
    // La page : le réseau d'abord (pour avoir la dernière version), le cache si hors ligne.
    e.respondWith(fetch(req).then(r => { const copy = r.clone(); caches.open(CACHE).then(c => c.put("./", copy)); return r; })
      .catch(() => caches.match("./", {ignoreSearch: true})));
    return;
  }
  e.respondWith(caches.match(req, {ignoreSearch: true}).then(hit => hit || fetch(req)));
});
