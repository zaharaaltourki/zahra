// Wazna shops service: runs on Cloudflare Workers at wazna.ly/api/*.
//
// Stores the shops that rent a price screen (Cloudflare KV, binding SHOPS):
//   shop:<ID>  -> { id, name, address, secret, pinSalt, pinHash, paidUntil,
//                   paused, settings, payments, createdAt, updatedAt }
//
// Who can do what:
//   - A shop's TV screen: reads its own board with the private screen link
//     (wazna.ly/screen/?s=<ID>.<secret>). Nothing else.
//   - The shop owner: changes the shop's prices with the shop code + PIN
//     (wazna.ly/shop). Too many wrong PINs lock the shop for 15 minutes.
//   - The Wazna owner (admin page): manages shops and subscriptions. The admin
//     page sends its GitHub key; it is checked with GitHub (must be the repo
//     owner's account with write access) and never stored.
//
// The board shows prices while the subscription is paid, plus GRACE_DAYS
// after the end date. After that it shows only "subscription ended".

const GRACE_DAYS = 3;
const KARATS = [24, 22, 21, 18];
const MODES = ['world', 'margin', 'own'];
const LOCK_AFTER = 8; // wrong PINs in a row
const LOCK_SECONDS = 15 * 60;
const CODE_CHARS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // no 0/O, 1/I/L

export const DEFAULT_SETTINGS = {
  mode: 'world',
  karats: [24, 22, 21, 18],
  margin: { 24: 0, 22: 0, 21: 0, 18: 0 },
  own: { 24: {}, 22: {}, 21: {}, 18: {} },
  show: { silver: true, lira: true, dollar: true },
};

// ---------- small helpers ----------

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
  });
}
const fail = (status, error) => json({ error }, status);

function randomString(n, chars) {
  const bytes = crypto.getRandomValues(new Uint8Array(n));
  let s = '';
  for (const b of bytes) s += chars[b % chars.length];
  return s;
}
const randomPin = () => randomString(6, '0123456789');

async function sha256Hex(text) {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('');
}
const hashPin = (salt, pin) => sha256Hex(`${salt}:${pin}`);

function safeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let r = 0;
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

/** Today's date in Libya (UTC+2, no summer time) as YYYY-MM-DD. */
export function libyaToday(now = new Date()) {
  return new Date(now.getTime() + 2 * 3600 * 1000).toISOString().slice(0, 10);
}
function dayNumber(ymd) {
  return Math.floor(Date.parse(`${ymd}T00:00:00Z`) / 86400000);
}
export function addMonths(ymd, months) {
  const [y, m, d] = ymd.split('-').map(Number);
  const target = new Date(Date.UTC(y, m - 1 + months, 1));
  const last = new Date(Date.UTC(target.getUTCFullYear(), target.getUTCMonth() + 1, 0)).getUTCDate();
  target.setUTCDate(Math.min(d, last));
  return target.toISOString().slice(0, 10);
}
function addDays(ymd, days) {
  return new Date((dayNumber(ymd) + days) * 86400000).toISOString().slice(0, 10);
}

/** active | grace (ended, still shown a few days) | expired | paused */
export function shopStatus(shop, today) {
  const daysLeft = dayNumber(shop.paidUntil) - dayNumber(today);
  let status = 'active';
  if (shop.paused) status = 'paused';
  else if (daysLeft < -GRACE_DAYS) status = 'expired';
  else if (daysLeft < 0) status = 'grace';
  return { status, daysLeft };
}

function num(v, min, max) {
  const n = typeof v === 'string' ? Number(v.trim()) : v;
  return typeof n === 'number' && Number.isFinite(n) && n >= min && n <= max ? Math.round(n * 100) / 100 : null;
}

/** Keeps only valid settings; anything unknown or out of range is dropped. */
export function cleanSettings(input) {
  const s = input && typeof input === 'object' ? input : {};
  const out = JSON.parse(JSON.stringify(DEFAULT_SETTINGS));
  if (MODES.includes(s.mode)) out.mode = s.mode;
  if (Array.isArray(s.karats)) {
    const k = KARATS.filter((x) => s.karats.map(Number).includes(x));
    if (k.length) out.karats = k;
  }
  for (const k of KARATS) {
    const m = num(s.margin?.[k], -1000, 5000);
    if (m !== null) out.margin[k] = m;
    const sell = num(s.own?.[k]?.sell, 1, 1000000);
    const buy = num(s.own?.[k]?.buy, 1, 1000000);
    out.own[k] = {};
    if (sell !== null) out.own[k].sell = sell;
    if (buy !== null) out.own[k].buy = buy;
  }
  for (const key of Object.keys(out.show)) {
    if (typeof s.show?.[key] === 'boolean') out.show[key] = s.show[key];
  }
  if (out.mode === 'own' && !out.karats.some((k) => out.own[k].sell)) {
    return { error: 'Enter a selling price for at least one karat' };
  }
  return out;
}

function cleanText(v, max) {
  return typeof v === 'string' ? v.replace(/\s+/g, ' ').trim().slice(0, max) : '';
}

/** What the admin page sees (no PIN data). */
function adminView(shop, today) {
  const { pinSalt, pinHash, ...rest } = shop;
  return { ...rest, ...shopStatus(shop, today), screen: `${shop.id}.${shop.secret}` };
}

/** What the shop owner sees after signing in. */
function ownerView(shop, today) {
  return {
    id: shop.id,
    name: shop.name,
    address: shop.address,
    paidUntil: shop.paidUntil,
    ...shopStatus(shop, today),
    settings: shop.settings,
    updatedAt: shop.updatedAt,
    screen: `${shop.id}.${shop.secret}`,
  };
}

async function readBody(request) {
  try {
    return await request.json();
  } catch {
    return {};
  }
}

const getShop = (env, id) =>
  typeof id === 'string' && /^[A-Z0-9]{4,12}$/.test(id) ? env.SHOPS.get(`shop:${id}`, 'json') : null;
const putShop = (env, shop) => env.SHOPS.put(`shop:${shop.id}`, JSON.stringify(shop));

// ---------- admin check (GitHub key of the repo owner) ----------

const adminCache = new Map(); // sha256(token) -> expiry time

async function isAdmin(request, env) {
  const auth = request.headers.get('authorization') || '';
  const token = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
  if (!token) return false;
  const key = await sha256Hex(token);
  if ((adminCache.get(key) || 0) > Date.now()) return true;
  const headers = {
    authorization: `Bearer ${token}`,
    accept: 'application/vnd.github+json',
    'user-agent': 'wazna-shops',
  };
  const user = await fetch('https://api.github.com/user', { headers });
  if (!user.ok) return false;
  const { login } = await user.json();
  if (!login || login.toLowerCase() !== env.OWNER.toLowerCase()) return false;
  const repo = await fetch(`https://api.github.com/repos/${env.OWNER}/${env.REPO}`, { headers });
  if (!repo.ok) return false;
  const { permissions } = await repo.json();
  if (!permissions?.push) return false;
  adminCache.set(key, Date.now() + 10 * 60 * 1000);
  return true;
}

// ---------- shop owner check (code + PIN) ----------

async function checkPin(env, id, pin) {
  const shop = await getShop(env, id);
  if (!shop) return { error: fail(401, 'Wrong shop code or PIN') };
  const lockKey = `fail:${shop.id}`;
  const fails = Number((await env.SHOPS.get(lockKey)) || 0);
  if (fails >= LOCK_AFTER) return { error: fail(429, 'Too many wrong PINs. Try again in 15 minutes.') };
  const ok = typeof pin === 'string' && safeEqual(await hashPin(shop.pinSalt, pin), shop.pinHash);
  if (!ok) {
    await env.SHOPS.put(lockKey, String(fails + 1), { expirationTtl: LOCK_SECONDS });
    return { error: fail(401, 'Wrong shop code or PIN') };
  }
  if (fails) await env.SHOPS.delete(lockKey);
  return { shop };
}

// ---------- routes ----------

async function board(url, env, today) {
  const [id, secret] = (url.searchParams.get('s') || '').split('.');
  const shop = await getShop(env, id);
  if (!shop || !safeEqual(secret || '', shop.secret)) return fail(404, 'Unknown screen');
  const st = shopStatus(shop, today);
  const out = { name: shop.name, address: shop.address, ...st, paidUntil: shop.paidUntil };
  if (st.status === 'active' || st.status === 'grace') {
    out.settings = shop.settings;
    out.updatedAt = shop.updatedAt;
  }
  return json(out);
}

async function owner(path, request, env, today) {
  const body = await readBody(request);
  const id = cleanText(body.id, 12).toUpperCase().replace(/[^A-Z0-9]/g, '');
  const { shop, error } = await checkPin(env, id, String(body.pin ?? ''));
  if (error) return error;

  if (path === 'login') return json(ownerView(shop, today));

  if (path === 'save') {
    const settings = cleanSettings(body.settings);
    if (settings.error) return fail(400, settings.error);
    shop.settings = settings;
    shop.updatedAt = new Date().toISOString();
    await putShop(env, shop);
    return json(ownerView(shop, today));
  }

  if (path === 'pin') {
    const newPin = String(body.newPin ?? '');
    if (!/^[0-9]{6,12}$/.test(newPin)) return fail(400, 'The new PIN must be 6 to 12 digits');
    shop.pinSalt = randomString(16, CODE_CHARS);
    shop.pinHash = await hashPin(shop.pinSalt, newPin);
    await putShop(env, shop);
    return json({ ok: true });
  }
  return fail(404, 'Not found');
}

async function newShopId(env) {
  for (let i = 0; i < 10; i++) {
    const id = randomString(6, CODE_CHARS);
    if (!(await env.SHOPS.get(`shop:${id}`))) return id;
  }
  throw new Error('Could not make a shop code');
}

async function admin(path, request, env, today) {
  if (!(await isAdmin(request, env))) return fail(401, 'Admin sign-in needed');

  if (path === 'shops' && request.method === 'GET') {
    const shops = [];
    let cursor;
    do {
      const page = await env.SHOPS.list({ prefix: 'shop:', cursor });
      for (const k of page.keys) {
        const s = await env.SHOPS.get(k.name, 'json');
        if (s) shops.push(adminView(s, today));
      }
      cursor = page.list_complete ? undefined : page.cursor;
    } while (cursor);
    shops.sort((a, b) => a.daysLeft - b.daysLeft);
    return json({ today, shops });
  }

  const body = await readBody(request);

  if (path === 'shops' && request.method === 'POST') {
    const name = cleanText(body.name, 60);
    if (!name) return fail(400, 'Enter the shop name');
    const trialDays = num(body.trialDays ?? 30, 0, 365) ?? 30;
    const pin = randomPin();
    const shop = {
      id: await newShopId(env),
      name,
      address: cleanText(body.address, 80),
      phone: cleanText(body.phone, 30),
      secret: randomString(24, CODE_CHARS),
      pinSalt: randomString(16, CODE_CHARS),
      pinHash: '',
      paidUntil: addDays(today, trialDays),
      paused: false,
      settings: JSON.parse(JSON.stringify(DEFAULT_SETTINGS)),
      payments: [],
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    };
    shop.pinHash = await hashPin(shop.pinSalt, pin);
    await putShop(env, shop);
    return json({ shop: adminView(shop, today), pin });
  }

  if (path === 'shop' && request.method === 'POST') {
    const shop = await getShop(env, cleanText(body.id, 12));
    if (!shop) return fail(404, 'Unknown shop');
    let pin;
    switch (body.action) {
      case 'extend': {
        const months = num(body.months, 1, 24);
        if (!months || !Number.isInteger(months)) return fail(400, 'Months must be 1 to 24');
        const from = shop.paidUntil >= today ? shop.paidUntil : today;
        shop.paidUntil = addMonths(from, months);
        shop.paused = false;
        shop.payments = [
          ...(shop.payments || []),
          { at: new Date().toISOString(), months, until: shop.paidUntil, note: cleanText(body.note, 80) },
        ].slice(-50);
        break;
      }
      case 'setUntil': {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(body.paidUntil || '') || Number.isNaN(dayNumber(body.paidUntil))) {
          return fail(400, 'Date must be YYYY-MM-DD');
        }
        shop.paidUntil = body.paidUntil;
        break;
      }
      case 'pause':
        shop.paused = true;
        break;
      case 'resume':
        shop.paused = false;
        break;
      case 'update': {
        const name = cleanText(body.name, 60);
        if (!name) return fail(400, 'Enter the shop name');
        shop.name = name;
        shop.address = cleanText(body.address, 80);
        shop.phone = cleanText(body.phone, 30);
        break;
      }
      case 'resetPin':
        pin = randomPin();
        shop.pinSalt = randomString(16, CODE_CHARS);
        shop.pinHash = await hashPin(shop.pinSalt, pin);
        await env.SHOPS.delete(`fail:${shop.id}`);
        break;
      case 'newScreenLink':
        shop.secret = randomString(24, CODE_CHARS);
        break;
      case 'delete':
        await env.SHOPS.delete(`shop:${shop.id}`);
        return json({ deleted: shop.id });
      default:
        return fail(400, 'Unknown action');
    }
    await putShop(env, shop);
    return json({ shop: adminView(shop, today), ...(pin ? { pin } : {}) });
  }
  return fail(404, 'Not found');
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname.replace(/^\/api\/?/, '').replace(/\/$/, '');
    const today = libyaToday();
    try {
      if (path === 'board' && request.method === 'GET') return await board(url, env, today);
      if (path.startsWith('shop/') && request.method === 'POST') {
        return await owner(path.slice(5), request, env, today);
      }
      if (path.startsWith('admin/')) return await admin(path.slice(6), request, env, today);
      if (path === 'health') return json({ ok: true, today });
      return fail(404, 'Not found');
    } catch (e) {
      console.error(e);
      return fail(500, 'Something went wrong. Try again.');
    }
  },
};
