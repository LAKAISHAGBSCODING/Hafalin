// Memasang server sinkron Hafalin di akun Cloudflare milik sendiri.
//   node pasang.mjs                 pasang atau perbarui
//   node pasang.mjs tambah <nama>   tambah orang baru dengan data sendiri
//   node pasang.mjs hapus <nama>    cabut akses seseorang
//   node pasang.mjs ganti <nama>    ganti kunci kalau tautannya bocor
//   node pasang.mjs tautan [nama]   lihat tautan sambungan
// Kunci tiap orang ada di server/pribadi/kunci.json. Jangan dibagikan dan
// jangan di-commit.
import { spawnSync } from 'node:child_process';
import { createHash, randomBytes } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const sini = dirname(fileURLToPath(import.meta.url));
const pribadi = join(sini, 'pribadi');
const berkas = join(pribadi, 'kunci.json');
const uji = process.argv.includes('--uji');
// Tanpa menampilkan tautan, misalnya saat hanya memperbarui.
const diam = process.argv.includes('--diam');
const [perintah = 'pasang', nama = ''] = process.argv.slice(2).filter((x) => !x.startsWith('--'));

const keluar = (pesan) => { console.error(`\n  ${pesan}\n`); process.exit(1); };
const sha = (...b) => { const h = createHash('sha256'); for (const x of b) h.update(x); return h.digest(); };
/** Sidik kunci masuk, sama dengan yang dihitung aplikasi. */
const sidik = (rahasia) => sha(sha('hafalin-masuk', Buffer.from(rahasia, 'base64url')).toString('base64url')).toString('hex');

const data = existsSync(berkas) ? JSON.parse(readFileSync(berkas, 'utf8')) : { url: '', orang: {} };
const simpan = () => { mkdirSync(pribadi, { recursive: true }); writeFileSync(berkas, JSON.stringify(data, null, 2)); };
const tautan = (hanya) => {
  if (!data.url) keluar('Servernya belum dipasang.');
  if (hanya && !data.orang[hanya]) keluar(`Tidak ada yang bernama ${hanya}.`);
  for (const [n, k] of Object.entries(data.orang)) if (!hanya || n === hanya) console.log(`\n  ${n}\n  ${data.url}/#${k}`);
  console.log('\n  Tiap tautan membuka semua data orang itu. Kirim hanya ke orangnya.\n');
};

if (perintah === 'tautan') { tautan(nama); process.exit(0); }
if (perintah === 'tambah') {
  if (!/^[\w -]{1,30}$/.test(nama)) keluar('Tulis namanya, misalnya: node pasang.mjs tambah budi');
  if (data.orang[nama]) keluar(`${nama} sudah ada. Lihat tautannya dengan: node pasang.mjs tautan`);
  data.orang[nama] = randomBytes(32).toString('base64url');
} else if (perintah === 'hapus') {
  if (!data.orang[nama]) keluar(`Tidak ada yang bernama ${nama || '(kosong)'}.`);
  delete data.orang[nama];
  if (!Object.keys(data.orang).length) keluar('Minimal harus ada satu orang.');
} else if (perintah === 'ganti') {
  if (!data.orang[nama]) keluar(`Tidak ada yang bernama ${nama || '(kosong)'}.`);
  data.orang[nama] = randomBytes(32).toString('base64url');
} else if (perintah !== 'pasang') keluar(`Perintah tidak dikenal: ${perintah}`);
if (!Object.keys(data.orang).length) data.orang.saya = randomBytes(32).toString('base64url');
simpan();

const web = join(sini, '..', 'build', 'web');
if (!existsSync(join(web, 'index.html'))) keluar('Versi web belum dibuat. Jalankan dulu: flutter build web --release --no-web-resources-cdn');
rmSync(join(sini, 'web'), { recursive: true, force: true });
cpSync(web, join(sini, 'web'), { recursive: true });

const pasang = join(pribadi, 'wrangler.json');
const dasar = JSON.parse(readFileSync(join(sini, 'wrangler.jsonc'), 'utf8').replace(/^\s*\/\/.*$/gm, ''));
dasar.main = '../worker.js';
dasar.assets.directory = '../web';
dasar.vars.KUNCI = Object.values(data.orang).map(sidik).join(',');
writeFileSync(pasang, JSON.stringify(dasar, null, 2));

const hasil = join(pribadi, 'hasil.json');
rmSync(hasil, { force: true });
const wrangler = (...a) => spawnSync(`npx --yes wrangler@4 ${a.join(' ')}`, {
  cwd: pribadi, shell: true, stdio: 'inherit',
  env: { ...process.env, WRANGLER_OUTPUT_FILE_PATH: hasil, WRANGLER_SEND_METRICS: 'false' },
}).status === 0;

if (uji) { if (!wrangler('deploy', '--config', 'wrangler.json', '--dry-run')) keluar('Uji pemasangan gagal.'); process.exit(0); }

const masuk = spawnSync('npx --yes wrangler@4 whoami --json', { cwd: pribadi, shell: true, stdio: 'ignore' }).status === 0;
if (!masuk) {
  console.log('\n  Browser terbuka ke Cloudflare. Masuk, lalu setujui.\n');
  if (!wrangler('login')) keluar('Belum masuk ke Cloudflare. Jalankan lagi.');
}
if (!wrangler('deploy', '--config', 'wrangler.json')) keluar('Belum berhasil. Baca pesan di atas, lalu jalankan lagi.');

const url = existsSync(hasil) && readFileSync(hasil, 'utf8').split('\n').filter(Boolean).map((b) => JSON.parse(b))
  .filter((x) => x.type === 'deploy').flatMap((x) => x.targets ?? []).find((t) => t.includes('workers.dev'));
if (url) { data.url = (url.startsWith('http') ? url : `https://${url}`).replace(/\/+$/, ''); simpan(); }
if (diam) console.log('\n  Server dan versi web sudah diperbarui.\n');
else {
  console.log('\n  Selesai. Tautan sambungan:');
  tautan();
}
