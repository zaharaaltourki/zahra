// Shared by the shop screen (wazna.ly/screen) and the shop owner page (wazna.ly/shop).
// World prices come from the same sources as the Wazna app.
(function () {
  var GOLD = 'https://api.gold-api.com/price/XAU';
  var SILVER = 'https://api.gold-api.com/price/XAG';
  var RATE = 'https://raw.githubusercontent.com/zaharaaltourki/zahra/main/config/rates.json';
  var GRAMS_PER_OUNCE = 31.1035;
  var LIRA_GRAMS = 7.988, LIRA_KARAT = 22;
  var KARATS = [24, 22, 21, 18];
  var CACHE = 'wazna_world_prices';

  // gold-api.com answers "Symbol not found" to any extra ?t=..., so only the
  // GitHub file (cached there for minutes) gets a cache-busting parameter.
  function getJson(url) {
    var bust = url.indexOf('githubusercontent.com') >= 0 ? (url.indexOf('?') < 0 ? '?' : '&') + 't=' + Date.now() : '';
    return fetch(url + bust, { cache: 'no-store' })
      .then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); });
  }

  /** { gold24, silver, usd, at } in LYD per gram; falls back to the last saved copy. */
  function loadWorld() {
    return Promise.all([getJson(GOLD), getJson(SILVER), getJson(RATE)]).then(function (r) {
      var usd = Number(r[2].usd_lyd_black_market);
      var w = {
        gold24: r[0].price / GRAMS_PER_OUNCE * usd,
        silver: r[1].price / GRAMS_PER_OUNCE * usd,
        usd: usd, at: new Date().toISOString()
      };
      if (!(w.gold24 > 0 && w.usd > 0)) throw new Error('bad prices');
      try { localStorage.setItem(CACHE, JSON.stringify(w)); } catch (e) {}
      return w;
    }).catch(function (e) {
      var saved = null;
      try { saved = JSON.parse(localStorage.getItem(CACHE)); } catch (x) {}
      if (saved) return saved;
      throw e;
    });
  }

  /** Rows the board shows for the shop's settings: [{ k, sell, buy }] and the lira. */
  function board(settings, world) {
    var s = settings || {}, mode = s.mode || 'world';
    var rows = [];
    (s.karats || KARATS).forEach(function (k) {
      var wp = world ? world.gold24 * k / 24 : null;
      var sell = null, buy = null;
      if (mode === 'own') {
        var o = (s.own || {})[k] || {};
        sell = o.sell || null; buy = o.buy || null;
      } else if (wp != null) {
        sell = wp + (mode === 'margin' ? Number((s.margin || {})[k] || 0) : 0);
      }
      if (sell) rows.push({ k: k, sell: sell, buy: buy, world: wp });
    });
    var liraGram = null;
    if (mode === 'own') {
      var o22 = (s.own || {})[LIRA_KARAT] || {};
      liraGram = o22.sell || null;
    } else if (world) {
      liraGram = world.gold24 * LIRA_KARAT / 24 + (mode === 'margin' ? Number((s.margin || {})[LIRA_KARAT] || 0) : 0);
    }
    return {
      mode: mode, rows: rows,
      hasBuy: rows.some(function (r) { return r.buy; }),
      lira: liraGram ? liraGram * LIRA_GRAMS : null
    };
  }

  var DAYS = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
  var MONTHS = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  /** Libya time (UTC+2) parts for a date. */
  // The TV's own clock can be wrong, so "now" follows the Wazna server's time
  // once it is known (see setServerTime); until then, the TV's clock.
  var clockOffset = 0;
  function setServerTime(serverMs) {
    if (!isNaN(serverMs) && serverMs > 0) clockOffset = serverMs - Date.now();
  }
  function libya(d) {
    var t = new Date((d ? new Date(d).getTime() : Date.now() + clockOffset) + 2 * 3600 * 1000);
    var two = function (n) { return (n < 10 ? '0' : '') + n; };
    return {
      time: two(t.getUTCHours()) + ':' + two(t.getUTCMinutes()),
      date: DAYS[t.getUTCDay()] + ' ' + t.getUTCDate() + ' ' + MONTHS[t.getUTCMonth()] + ' ' + t.getUTCFullYear()
    };
  }

  function money(n) { return Math.round(n).toLocaleString('en-US'); }

  window.Wazna = { KARATS: KARATS, loadWorld: loadWorld, board: board, libya: libya, setServerTime: setServerTime, money: money };
})();
