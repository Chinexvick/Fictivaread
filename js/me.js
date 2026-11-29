/* The signed-in reader's data and the actions every page shares. Same account, same rules and same API as the app. */
window.FRM = (() => {
  let D = null, CFG = null;
  const out = {};
  out.load = async (force) => {
    if (!FR.signedIn()) return null;
    if (D && !force) return D;
    try { D = await FR.api('bootstrap'); } catch { D = null; }
    return D;
  };
  out.cfg = async () => { if (!CFG) CFG = await FR.config(); return CFG; };
  out.data = () => D;
  const rowsIds = (a, k) => new Set((a || []).map((x) => (typeof x === 'string' ? x : x[k])));
  out.inLibrary = (id) => rowsIds(D && D.library, 'book_id').has(id);
  out.following = (name) => !!D && (D.follows || []).some((x) => (x.author || x) === name);
  out.unlocked = (id, n) => !!D && (D.unlocks || []).some((u) => u.book_id === id && u.chapter === n);
  out.subUntil = (id) => { const s = D && (D.subs || []).find((x) => x.book_id === id); return s && new Date(s.until) > new Date() ? new Date(s.until) : null; };
  out.progressOf = (id) => ((D && D.progress) || []).find((p) => p.book_id === id);
  out.myReview = (id) => ((D && D.my_reviews) || []).find((r) => r.book_id === id);
  out.me = () => D && D.me;
  out.mine = (b) => !!D && b.author_id === D.me.id;

  /* Pay on the secure payment page, then come back to the page you were on. */
  out.pay = async (body) => {
    try {
      const r = await FR.api('pay-start', { ...body, next: location.pathname + location.search + location.hash });
      sessionStorage.setItem('fr_pay_ref', r.ref);
      const u = FR.safeUrl(r.url);
      if (!u) throw new Error('Could not open the payment page.');
      location.href = u;
    } catch (e) { FR.toast(e.message); }
  };
  /* Back from the payment page: confirm it, then tell the page to refresh. */
  out.settle = async () => {
    const q = new URLSearchParams(location.search), ref = q.get('paid') || sessionStorage.getItem('fr_pay_ref');
    if (!ref || !FR.signedIn()) return false;
    sessionStorage.removeItem('fr_pay_ref');
    if (q.has('paid')) { q.delete('paid'); history.replaceState(null, '', location.pathname + (q.toString() ? '?' + q : '') + location.hash); }
    try {
      for (let i = 0; i < 8; i++) {
        const s = await FR.api('pay-status', { ref });
        if (s.status === 'paid') { FR.toast('Payment confirmed. Thank you!'); D = null; await out.load(); return true; }
        if (s.status === 'failed') { FR.toast('That payment did not go through.'); return false; }
        await new Promise((r) => setTimeout(r, 2000));
      }
      FR.toast('Your payment is still being confirmed. It will show up in a moment.');
    } catch {}
    return false;
  };
  out.needLogin = () => { FR.toast('Log in to do that. It is free to join.'); setTimeout(() => (location.href = '/login/?next=' + encodeURIComponent(location.pathname + location.search)), 900); };
  /* Run an action, show a message, refresh local data. */
  out.run = async (action, body, msg) => {
    if (!FR.signedIn()) return out.needLogin(), null;
    try { const r = await FR.api(action, body); if (msg) FR.toast(msg); await out.load(true); return r || {}; } catch (e) { FR.toast(e.message); return null; }
  };
  out.stars = (n) => '★'.repeat(Math.round(n)) + '☆'.repeat(5 - Math.round(n));
  out.share = async (title, url) => {
    url = url || location.href;
    try { if (navigator.share) { await navigator.share({ title, url }); return; } } catch { return; }
    try { await navigator.clipboard.writeText(url); FR.toast('Link copied'); } catch { FR.toast(url); }
  };
  return out;
})();
