// Jalankan: node --test server/tes/server.test.mjs   (butuh `npx wrangler`)
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { createHash, randomBytes, webcrypto as wc } from 'node:crypto';
import { cpSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const url = 'http://127.0.0.1:8799';
const masuk = randomBytes(32).toString('base64url');
const teman = randomBytes(32).toString('base64url');
const sidik = (x) => createHash('sha256').update(x).digest('hex');
let p;
const api = (o = {}, q = '', kunci = masuk) => fetch(`${url}/api/isi${q}`, { ...o, headers: { authorization: `Bearer ${kunci}` } });
const kirim = (dari, isi) => api({ method: 'POST', body: JSON.stringify({ dari, isi }) });
const nama = (s) => createHash('sha256').update(s).digest('base64url').slice(0, 22);

before(async () => {
  const d = mkdtempSync(join(tmpdir(), 'hafalin-'));
  cpSync(new URL('..', import.meta.url), d, { recursive: true, filter: (f) => !/node_modules|\.wrangler|pribadi|[\\/]web$/.test(f) });
  mkdirSync(join(d, 'web'), { recursive: true });
  writeFileSync(join(d, 'web', 'index.html'), '<!doctype html><title>Hafalin</title>');
  const f = join(d, 'wrangler.jsonc');
  writeFileSync(f, readFileSync(f, 'utf8').replace('__KUNCI__', [masuk, teman].map(sidik).join(',')));
  p = spawn('npx', ['--yes', 'wrangler@4', 'dev', '--port', '8799', '--ip', '127.0.0.1'], { cwd: d, detached: true, stdio: 'ignore', env: { ...process.env, WRANGLER_SEND_METRICS: 'false', CI: '1' } });
  for (let i = 0; i < 180; i++) {
    try { await fetch(url); return; } catch { await new Promise((r) => setTimeout(r, 1000)); }
  }
  throw new Error('server tidak menyala');
});
after(() => { try { process.kill(-p.pid); } catch {} });

test('tanpa kunci atau kunci salah ditolak', async () => {
  assert.equal((await fetch(`${url}/api/isi`)).status, 401);
  assert.equal((await api({}, '', 'salah')).status, 401);
});
test('web tampil dari alamat yang sama', async () => {
  assert.match(await (await fetch(url)).text(), /Hafalin/);
});
test('isi rusak ditolak', async () => {
  assert.equal((await kirim(0, [{ k: 'pendek', b: 'x' }])).status, 400);
  assert.equal((await kirim(-1, [{ k: nama('a'), b: 'x' }])).status, 400);
  assert.equal((await kirim(0, Array(201).fill({ k: nama('a'), b: 'x' }))).status, 400);
  assert.equal((await api({}, '?dari=abc')).status, 400);
});
test('dua perangkat: yang ketinggalan harus mengambil dulu', async () => {
  const k = await wc.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt']);
  const iv = randomBytes(12);
  const b = Buffer.concat([iv, Buffer.from(await wc.subtle.encrypt({ name: 'AES-GCM', iv }, k, Buffer.from('das Haus')))]).toString('base64');
  assert.deepEqual(await (await kirim(0, [{ k: nama('kata1'), b }])).json(), { n: 1 });
  const telat = await kirim(0, [{ k: nama('kata1'), b: 'laptop' }]);
  assert.equal(telat.status, 409);
  const x = await (await api({}, '?dari=0')).json();
  assert.equal(x.isi[0].b, b); // tidak tertimpa
  const c = Buffer.from(x.isi[0].b, 'base64');
  assert.equal(Buffer.from(await wc.subtle.decrypt({ name: 'AES-GCM', iv: c.subarray(0, 12) }, k, c.subarray(12))).toString(), 'das Haus');
  assert.equal((await kirim(x.n, [{ k: nama('kata1'), b: 'laptop' }])).status, 200);
  const y = await (await api({}, '?dari=1')).json();
  assert.deepEqual([y.n, y.isi.length, y.isi[0].b], [2, 1, 'laptop']);
});
test('dikirim bersamaan: hanya satu yang masuk', async () => {
  const r = await Promise.all(['x', 'y', 'z'].map((s) => kirim(2, [{ k: nama(s), b: s }])));
  assert.deepEqual(r.map((a) => a.status).sort(), [200, 409, 409]);
});
test('5.000 baris diambil per halaman tanpa ada yang hilang', async () => {
  let n = 3;
  for (let i = 0; i < 25; i++) n = (await (await kirim(n, Array.from({ length: 200 }, (_, j) => ({ k: nama(`w${i}-${j}`), b: 'i'.repeat(300) })))).json()).n;
  let dari = 0, ada = new Set(), lagi = true;
  while (lagi) { const x = await (await api({}, `?dari=${dari}`)).json(); x.isi.forEach((i) => ada.add(i.k)); dari = x.n; lagi = x.lagi; }
  assert.equal(ada.size, 5002);
  assert.equal(dari, 5003);
});
test('baris besar dibagi beberapa halaman', async () => {
  let n = 5003;
  for (let i = 0; i < 3; i++) n = (await (await kirim(n, Array.from({ length: 10 }, (_, j) => ({ k: nama(`b${i}-${j}`), b: 'B'.repeat(200_000) })))).json()).n;
  let dari = 5003, jml = 0, hal = 0, lagi = true;
  while (lagi) { const x = await (await api({}, `?dari=${dari}`)).json(); jml += x.isi.length; dari = x.n; lagi = x.lagi; hal++; }
  assert.deepEqual([jml, hal], [30, 2]);
});
test('data teman terpisah penuh', async () => {
  assert.deepEqual(await (await api({}, '?dari=0', teman)).json(), { isi: [], n: 0, lagi: false });
  const r = await api({ method: 'POST', body: JSON.stringify({ dari: 0, isi: [{ k: nama('kata1'), b: 'punya teman' }] }) }, '', teman);
  assert.equal(r.status, 200);
  const punyaku = await (await api({}, '?dari=1')).json();
  assert.equal(punyaku.isi[0].b, 'laptop');
  assert.equal((await (await api({}, '?dari=0', teman)).json()).isi.length, 1);
});
