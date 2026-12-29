// Penghubung Hafalin antar perangkat (HP, laptop, dan web untuk iPhone).
// Isinya sudah terkunci sebelum sampai di sini; yang disimpan hanya data acak bernomor urut.
import { DurableObject } from 'cloudflare:workers';

const MAKS_BARIS = 200; // baris per permintaan
const MAKS_ISI = 1_000_000; // huruf per baris
const MAKS_HALAMAN = 4_000_000; // huruf per halaman ambil

export class Ruang extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec('CREATE TABLE IF NOT EXISTS isi (k TEXT PRIMARY KEY, n INTEGER NOT NULL, b TEXT NOT NULL)');
    this.sql.exec('CREATE UNIQUE INDEX IF NOT EXISTS urut ON isi (n)');
  }

  terakhir() {
    return this.sql.exec('SELECT COALESCE(MAX(n), 0) AS n FROM isi').one().n;
  }

  /** Isi yang lebih baru dari nomor `dari`, paling lama dulu. */
  ambil(dari) {
    const isi = [];
    let besar = 0;
    let lagi = false;
    for (const x of this.sql.exec('SELECT k, n, b FROM isi WHERE n > ? ORDER BY n LIMIT ?', dari, MAKS_BARIS + 1)) {
      if (isi.length === MAKS_BARIS || (isi.length && besar + x.b.length > MAKS_HALAMAN)) {
        lagi = true;
        break;
      }
      isi.push(x);
      besar += x.b.length;
    }
    return { isi, n: isi.length ? isi[isi.length - 1].n : dari, lagi };
  }

  /**
   * Simpan isi. Ditolak kalau ada isi yang lebih baru dari `dari`: pengirim
   * harus mengambil dan menggabungkannya dulu, supaya tidak menimpa perubahan
   * perangkat lain yang belum dilihatnya.
   */
  kirim(dari, isi) {
    return this.ctx.storage.transactionSync(() => {
      let n = this.terakhir();
      if (n !== dari) return { basi: true, n };
      for (const { k, b } of isi) {
        this.sql.exec(
          'INSERT INTO isi (k, n, b) VALUES (?1, ?2, ?3) ON CONFLICT (k) DO UPDATE SET n = ?2, b = ?3',
          k, ++n, b,
        );
      }
      return { basi: false, n };
    });
  }
}

const jawab = (x, status = 200) =>
  Response.json(x, { status, headers: { 'cache-control': 'no-store' } });

const sidik = async (s) =>
  [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)))]
    .map((x) => x.toString(16).padStart(2, '0')).join('');

const nomor = (x) => Number.isSafeInteger(x) && x >= 0;
const barisSah = (i) =>
  typeof i?.k === 'string' && /^[\w-]{22}$/.test(i.k) &&
  typeof i.b === 'string' && i.b.length > 0 && i.b.length <= MAKS_ISI;

export default {
  async fetch(req, env) {
    const u = new URL(req.url);
    if (!u.pathname.startsWith('/api/')) return env.ASSETS.fetch(req);

    const kunci = (req.headers.get('authorization') || '').replace(/^Bearer /, '');
    // Tiap orang punya kunci dan ruang data sendiri; daftar sidiknya dipisah koma.
    const orang = kunci && (await sidik(kunci));
    if (!orang || !env.KUNCI.split(',').includes(orang)) return jawab({ salah: 'kunci' }, 401);
    if (u.pathname !== '/api/isi') return jawab({ salah: 'alamat' }, 404);

    const ruang = env.RUANG.get(env.RUANG.idFromName(orang));
    if (req.method === 'GET') {
      const dari = Number(u.searchParams.get('dari') ?? 0);
      return nomor(dari) ? jawab(await ruang.ambil(dari)) : jawab({ salah: 'isi' }, 400);
    }
    if (req.method === 'POST') {
      const x = await req.json().catch(() => null);
      const sah = nomor(x?.dari) && Array.isArray(x.isi) && x.isi.length > 0 &&
        x.isi.length <= MAKS_BARIS && x.isi.every(barisSah);
      if (!sah) return jawab({ salah: 'isi' }, 400);
      const r = await ruang.kirim(x.dari, x.isi);
      return r.basi ? jawab({ salah: 'basi', n: r.n }, 409) : jawab({ n: r.n });
    }
    return jawab({ salah: 'cara' }, 405);
  },
};
