// Run: node --test worker/test
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker, { addMonths, cleanSettings, shopStatus, libyaToday } from '../src/index.js';

function fakeKV() {
  const m = new Map();
  return {
    m,
    async get(k, type) { const v = m.get(k); return v == null ? null : type === 'json' ? JSON.parse(v) : v; },
    async put(k, v) { m.set(k, v); },
    async delete(k) { m.delete(k); },
    async list({ prefix }) { return { keys: [...m.keys()].filter((k) => k.startsWith(prefix)).map((name) => ({ name })), list_complete: true }; },
  };
}
const env = () => ({ SHOPS: fakeKV(), OWNER: 'zaharaaltourki', REPO: 'zahra' });

// GitHub answers: the owner's key works, anything else does not.
globalThis.fetch = async (url, opts) => {
  const ok = opts.headers.authorization === 'Bearer good-key';
  if (url.endsWith('/user')) return new Response(JSON.stringify(ok ? { login: 'zaharaaltourki' } : { login: 'someone' }), { status: ok ? 200 : 200 });
  return new Response(JSON.stringify({ permissions: { push: ok } }), { status: 200 });
};

const call = async (e, method, path, body, key) => {
  const res = await worker.fetch(new Request(`https://wazna.ly/api/${path}`, {
    method, headers: { 'content-type': 'application/json', ...(key ? { authorization: `Bearer ${key}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  }), e);
  return { status: res.status, data: await res.json() };
};

test('dates and status', () => {
  assert.equal(addMonths('2026-01-31', 1), '2026-02-28');
  assert.equal(addMonths('2026-12-16', 12), '2027-12-16');
  assert.equal(libyaToday(new Date('2026-12-15T23:30:00Z')), '2026-12-16');
  assert.deepEqual(shopStatus({ paidUntil: '2026-12-20' }, '2026-12-16'), { status: 'active', daysLeft: 4 });
  assert.equal(shopStatus({ paidUntil: '2026-12-14' }, '2026-12-16').status, 'grace');
  assert.equal(shopStatus({ paidUntil: '2026-12-01' }, '2026-12-16').status, 'expired');
  assert.equal(shopStatus({ paidUntil: '2027-12-01', paused: true }, '2026-12-16').status, 'paused');
});

test('settings are cleaned', () => {
  const s = cleanSettings({ mode: 'own', karats: [21, 99, '18'], own: { 21: { sell: '1445', buy: 'x' } }, margin: { 24: 1e9 }, show: { silver: false, hack: true } });
  assert.equal(s.mode, 'own');
  assert.deepEqual(s.karats, [21, 18]);
  assert.deepEqual(s.own[21], { sell: 1445 });
  assert.equal(s.margin[24], 0);
  assert.equal(s.show.silver, false);
  assert.equal(s.show.hack, undefined);
  assert.ok(cleanSettings({ mode: 'own' }).error);
  assert.equal(cleanSettings({ mode: 'nope' }).mode, 'world');
});

test('admin needs the owner GitHub key', async () => {
  const e = env();
  assert.equal((await call(e, 'GET', 'admin/shops')).status, 401);
  assert.equal((await call(e, 'GET', 'admin/shops', null, 'stranger-key')).status, 401);
  assert.equal((await call(e, 'GET', 'admin/shops', null, 'good-key')).status, 200);
});

test('full shop flow: create, screen, owner edits, expiry, extend', async () => {
  const e = env();
  const made = await call(e, 'POST', 'admin/shops', { name: 'مجوهرات النور', address: 'طرابلس', trialDays: 30 }, 'good-key');
  assert.equal(made.status, 200);
  const { shop, pin } = made.data;
  assert.match(pin, /^\d{6}$/);
  assert.equal(shop.pinHash, undefined);
  assert.equal(shop.status, 'active');

  // Screen with the right link sees the board; a wrong secret does not.
  let b = await call(e, 'GET', `board?s=${shop.screen}`);
  assert.equal(b.status, 200);
  assert.equal(b.data.name, 'مجوهرات النور');
  assert.equal(b.data.settings.mode, 'world');
  assert.equal((await call(e, 'GET', `board?s=${shop.id}.WRONG`)).status, 404);

  // Owner signs in and saves own prices.
  assert.equal((await call(e, 'POST', 'shop/login', { id: shop.id, pin: '000000' })).status, 401);
  const login = await call(e, 'POST', 'shop/login', { id: shop.id.toLowerCase(), pin });
  assert.equal(login.status, 200);
  assert.equal(login.data.screen, shop.screen);
  const saved = await call(e, 'POST', 'shop/save', { id: shop.id, pin, settings: { mode: 'own', own: { 21: { sell: 1445, buy: 1360 } } } });
  assert.equal(saved.status, 200);
  b = await call(e, 'GET', `board?s=${shop.screen}`);
  assert.deepEqual(b.data.settings.own[21], { sell: 1445, buy: 1360 });

  // Owner changes the PIN.
  assert.equal((await call(e, 'POST', 'shop/pin', { id: shop.id, pin, newPin: '12' })).status, 400);
  assert.equal((await call(e, 'POST', 'shop/pin', { id: shop.id, pin, newPin: '24681357' })).status, 200);
  assert.equal((await call(e, 'POST', 'shop/login', { id: shop.id, pin: '24681357' })).status, 200);

  // Subscription ends: the board hides prices.
  const stored = JSON.parse(e.SHOPS.m.get(`shop:${shop.id}`));
  stored.paidUntil = '2020-01-01';
  e.SHOPS.m.set(`shop:${shop.id}`, JSON.stringify(stored));
  b = await call(e, 'GET', `board?s=${shop.screen}`);
  assert.equal(b.data.status, 'expired');
  assert.equal(b.data.settings, undefined);

  // Payment: +1 month from today brings it back.
  const ext = await call(e, 'POST', 'admin/shop', { id: shop.id, action: 'extend', months: 1, note: 'cash' }, 'good-key');
  assert.equal(ext.data.shop.status, 'active');
  assert.equal(ext.data.shop.paidUntil, addMonths(libyaToday(), 1));
  assert.equal(ext.data.shop.payments.length, 1);
  b = await call(e, 'GET', `board?s=${shop.screen}`);
  assert.equal(b.data.status, 'active');

  // Pause hides it; a new screen link makes the old one stop working.
  await call(e, 'POST', 'admin/shop', { id: shop.id, action: 'pause' }, 'good-key');
  assert.equal((await call(e, 'GET', `board?s=${shop.screen}`)).data.status, 'paused');
  const nl = await call(e, 'POST', 'admin/shop', { id: shop.id, action: 'newScreenLink' }, 'good-key');
  assert.equal((await call(e, 'GET', `board?s=${shop.screen}`)).status, 404);
  assert.equal((await call(e, 'GET', `board?s=${nl.data.shop.screen}`)).status, 200);

  const list = await call(e, 'GET', 'admin/shops', null, 'good-key');
  assert.equal(list.data.shops.length, 1);
  await call(e, 'POST', 'admin/shop', { id: shop.id, action: 'delete' }, 'good-key');
  assert.equal((await call(e, 'GET', 'admin/shops', null, 'good-key')).data.shops.length, 0);
});

test('too many wrong PINs lock the shop', async () => {
  const e = env();
  const { shop, pin } = (await call(e, 'POST', 'admin/shops', { name: 'X' }, 'good-key')).data;
  for (let i = 0; i < 8; i++) assert.equal((await call(e, 'POST', 'shop/login', { id: shop.id, pin: '999999' })).status, 401);
  assert.equal((await call(e, 'POST', 'shop/login', { id: shop.id, pin })).status, 429);
  const reset = await call(e, 'POST', 'admin/shop', { id: shop.id, action: 'resetPin' }, 'good-key');
  assert.equal((await call(e, 'POST', 'shop/login', { id: shop.id, pin: reset.data.pin })).status, 200);
});
