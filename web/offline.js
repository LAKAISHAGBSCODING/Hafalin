// Pasang sw.js, lalu simpan berkas yang sudah telanjur dimuat sebelum sw.js
// aktif, supaya kunjungan pertama pun cukup untuk dipakai offline.
if ('serviceWorker' in navigator) {
  addEventListener('load', async () => {
    try {
      await navigator.serviceWorker.register('sw.js');
      await navigator.serviceWorker.ready;
      const simpan = async () => {
        const simpanan = await caches.open('hafalin');
        // Yang belum tentu dimuat di kunjungan pertama ikut disimpan.
        const alamat = new Set([
          '.',
          'assets/assets/brand/logo.png',
          'assets/assets/sounds/benar.wav',
          'assets/assets/sounds/salah.wav',
        ].map((x) => new URL(x, document.baseURI).href));
        for (const r of performance.getEntriesByType('resource')) {
          const u = new URL(r.name);
          if (u.origin === location.origin && !u.pathname.startsWith('/api/')) alamat.add(u.origin + u.pathname);
        }
        for (const a of alamat) {
          if (!(await simpanan.match(a, { ignoreSearch: true }))) await simpanan.add(a).catch(() => {});
        }
      };
      setTimeout(simpan, 4000);
      setTimeout(simpan, 20000);
    } catch (e) {
      console.warn('Mode offline tidak tersedia', e);
    }
  });
}
