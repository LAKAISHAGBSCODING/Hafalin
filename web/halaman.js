// Hal yang hanya ada di browser: memuat ulang saat penyimpanan putus, dan
// membawa sambungan saat Hafalin ditambahkan ke Layar Utama iPhone.
(() => {
  const iphone = /iPhone|iPad|iPod/.test(navigator.userAgent) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  const terpasang = navigator.standalone === true || matchMedia('(display-mode: standalone)').matches;
  const TERTUNDA = 'hafalin-tertunda', TERAKHIR = 'hafalin-muat-ulang', PUTUS = 'hafalin-putus';
  const coba = (f, lain) => { try { return f(); } catch (_) { return lain; } };

  // Di iPhone, manifest membuat ikon Layar Utama selalu membuka alamat awal,
  // sehingga sambungannya tidak terbawa. Nama dan ikonnya sudah ada di <meta>.
  if (!iphone) {
    const l = document.createElement('link');
    l.rel = 'manifest';
    l.href = 'manifest.json';
    document.head.append(l);
  }

  let semula = null, bagian = '';
  window.hafalinHalaman = {
    iphone: () => iphone,
    terpasang: () => terpasang,
    // Muat ulang, lalu lanjutkan menyambungkan. False kalau baru saja dicoba,
    // supaya tidak berulang terus.
    muatUlang: (tautan) => coba(() => {
      const s = sessionStorage;
      if (Date.now() - Number(s.getItem(TERAKHIR) || 0) < 30000) return false;
      s.setItem(TERAKHIR, String(Date.now()));
      if (tautan) s.setItem(TERTUNDA, tautan);
      location.reload();
      return true;
    }, false),
    ambilTertunda: () => coba(() => {
      const t = sessionStorage.getItem(TERTUNDA) || '';
      sessionStorage.removeItem(TERTUNDA);
      return t;
    }, ''),
    // Safari menyimpan alamat yang sedang terbuka ke ikon Layar Utama.
    bawaTautan: (tautan) => {
      if (tautan && semula === null) {
        semula = location.href;
        bagian = new URL(tautan).hash;
        // Selalu di alamat yang sedang dibuka; browser menolak asal lain.
        history.replaceState(history.state, '', '/' + bagian);
      } else if (!tautan && semula !== null) {
        if (location.hash === bagian) history.replaceState(history.state, '', semula);
        semula = null;
      }
    },
    // Yang sengaja diputus tidak disambungkan lagi oleh ikon Layar Utama.
    diputus: () => coba(() => localStorage.getItem(PUTUS) === '1', false),
    catatPutus: (ya) => coba(() => ya ? localStorage.setItem(PUTUS, '1') : localStorage.removeItem(PUTUS)),
  };
})();
