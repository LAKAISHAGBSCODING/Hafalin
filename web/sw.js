// Supaya versi web tetap terbuka tanpa internet. Selalu memakai berkas terbaru
// kalau ada internet; simpanan hanya dipakai saat tidak ada.
const SIMPANAN = 'hafalin';

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (e) => {
  const u = new URL(e.request.url);
  // Data sinkron tidak pernah disimpan di sini.
  if (e.request.method !== 'GET' || u.origin !== location.origin || u.pathname.startsWith('/api/')) return;
  e.respondWith((async () => {
    const simpanan = await caches.open(SIMPANAN);
    try {
      const jawaban = await fetch(e.request);
      if (jawaban.ok) await simpanan.put(e.request, jawaban.clone());
      return jawaban;
    } catch (salah) {
      const lama = await simpanan.match(e.request, { ignoreSearch: true });
      if (lama) return lama;
      throw salah;
    }
  })());
});
