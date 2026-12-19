/* Fictiva Read web: talks to the same API as the app through a same-origin proxy (/api). */
window.FR = (() => {
  const KEY = 'fr_web_token';
  const tok = { get: () => { try { return localStorage.getItem(KEY); } catch { return null; } }, set: (t) => { try { localStorage.setItem(KEY, t); } catch {} }, clear: () => { try { localStorage.removeItem(KEY); } catch {} } };
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  async function call(path, body = {}, { auth = true } = {}) {
    let last;
    for (let i = 0; i < 5; i++) {
      const t = auth ? tok.get() : null;
      let r, text;
      try {
        r = await fetch(path, { method: 'POST', headers: { 'content-type': 'application/json', ...(t ? { authorization: 'Bearer ' + t } : {}) }, body: JSON.stringify(body), credentials: 'omit' });
        text = await r.text();
      } catch { last = new Error('Network problem. Check your connection and try again.'); await sleep(500); continue; }
      if (text.trimStart().startsWith('<')) { last = new Error('The service is busy. Please try again.'); await sleep(600 + i * 400); continue; }
      let d = {};
      try { d = text ? JSON.parse(text) : {}; } catch { last = new Error('Unexpected response.'); continue; }
      if (r.status === 401 && t) { tok.clear(); if (!location.pathname.startsWith('/login')) location.href = '/login/?next=' + encodeURIComponent(location.pathname + location.search + location.hash); throw new Error('Please sign in again.'); }
      if (!r.ok) { const e = new Error(d.error || 'Something went wrong.'); e.status = r.status; throw e; }
      return d;
    }
    throw last || new Error('Something went wrong.');
  }
  const api = (action, body, o) => call('/api/v1/' + action, body, o);
  const auth = (action, body) => call('/api/auth/' + action, body, { auth: false });
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const naira = (n) => '₦' + Math.round(n).toLocaleString('en-NG');
  const usd = (c) => '$' + (c / 100).toFixed(2);
  const compact = (n) => (n >= 1e6 ? (n / 1e6).toFixed(1) + 'M' : n >= 1e3 ? (n / 1e3).toFixed(1) + 'K' : '' + n);
  const ago = (d) => { const s = (Date.now() - new Date(d)) / 1000; if (s < 60) return 'just now'; if (s < 3600) return Math.round(s / 60) + 'm ago'; if (s < 86400) return Math.round(s / 3600) + 'h ago'; return Math.round(s / 86400) + 'd ago'; };
  const assetUrl = (id) => (id ? '/api/asset?id=' + encodeURIComponent(id) : '');
  const toast = (m) => { let t = document.getElementById('toast'); if (!t) { t = document.createElement('div'); t.id = 'toast'; t.setAttribute('role', 'status'); document.body.appendChild(t); } t.textContent = m; t.className = 'show on'; clearTimeout(toast._t); toast._t = setTimeout(() => (t.className = ''), 3200); };
  const signedIn = () => !!tok.get();
  const logout = () => { tok.clear(); location.href = '/'; };
  const safeUrl = (u) => { try { const x = new URL(u); return x.protocol === 'https:' ? x.href : ''; } catch { return ''; } };
  /* Catalog and config: a static snapshot shipped with the site shows instantly and is never challenged;
     the live API refreshes it. Books therefore always appear, even when the API is busy. */
  const snap = async (f) => { try { const r = await fetch('/' + f + '.json', { cache: 'no-cache' }); return r.ok ? await r.json() : null; } catch { return null; } };
  let _cat, _cfg;
  const catalog = async () => { if (_cat) return _cat; const [s, live] = [await snap('catalog'), call('/api/v1/catalog', {}, { auth: false }).catch(() => null)]; _cat = live ? await Promise.race([live, new Promise((r) => setTimeout(() => r(null), s ? 2500 : 20000))]) : null; _cat = _cat || s || { books: [] }; return _cat; };
  const config = async () => { if (_cfg) return _cfg; const s = await snap('config'); const live = await Promise.race([call('/api/v1/config', {}, { auth: false }).catch(() => null), new Promise((r) => setTimeout(() => r(null), s ? 2500 : 20000))]); _cfg = live || s || {}; return _cfg; };
  /* Meta Pixel standard events. The base code (js/pixel.js) is loaded once on every page; this only sends events.
     Each call is de-duplicated by key (this tab's session or forever on this browser) and carries an eventID. */
  const _seen = new Set();
  const px = (name, data, o = {}) => {
    try {
      if (typeof window.fbq !== 'function') return false;
      const key = o.key ? 'frpx:' + o.key : '';
      if (key) {
        if (_seen.has(key)) return false;
        const st = o.forever ? localStorage : sessionStorage;
        try { if (st.getItem(key)) { _seen.add(key); return false; } st.setItem(key, '1'); } catch {}
        _seen.add(key);
      }
      window.fbq('track', name, data || {}, o.key ? { eventID: o.key } : undefined);
      return true;
    } catch { return false; }
  };
  return { px, catalog, config, api, auth, tok, esc, naira, usd, compact, ago, assetUrl, toast, signedIn, logout, safeUrl };
})();
