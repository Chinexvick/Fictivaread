(async () => {
  const id = new URLSearchParams(location.search).get('id') || '';
  const main = document.getElementById('main');
  let b;
  try {
    const cat = await FR.catalog();
    b = (cat.books || []).find((x) => x.id === id);
  } catch (e) { main.innerHTML = `<p class="empty">${FR.esc(e.message)}</p>`; return; }
  if (!b) { main.innerHTML = '<p class="empty">This story could not be found. <a href="/" style="color:var(--rose);font-weight:600">Back to home</a></p>'; return; }
  document.title = b.title + ' by ' + b.author + ' | Read online free on Fictiva Read';
  /* A reader has opened a real book page. Once per book per browser session (a refresh or the reader page does not repeat it). */
  FR.px('ViewContent', { content_type: 'product', content_ids: [id], content_name: b.title, content_category: b.genre || '' }, { key: 'vc:' + id });
  (() => {
    const set = (sel, attr, val, mk) => { let el = document.querySelector(sel); if (!el) { el = document.createElement(mk[0]); Object.entries(mk[1]).forEach(([k, v]) => el.setAttribute(k, v)); document.head.appendChild(el); } el.setAttribute(attr, val); };
    const desc = ((b.blurb || '').replace(/\s+/g, ' ').trim().slice(0, 155)) || (b.title + ' is a ' + b.genre + ' story on Fictiva Read.');
    const url = location.origin + '/book/?id=' + encodeURIComponent(id), img = b.cover_asset ? location.origin + '/api/asset?id=' + encodeURIComponent(b.cover_asset) : location.origin + '/img/social.jpg';
    set('meta[name=description]', 'content', desc, ['meta', { name: 'description' }]);
    set('link[rel=canonical]', 'href', url, ['link', { rel: 'canonical' }]);
    set('meta[property="og:title"]', 'content', document.title, ['meta', { property: 'og:title' }]);
    set('meta[property="og:description"]', 'content', desc, ['meta', { property: 'og:description' }]);
    set('meta[property="og:image"]', 'content', img, ['meta', { property: 'og:image' }]);
    set('meta[property="og:url"]', 'content', url, ['meta', { property: 'og:url' }]);
    set('meta[property="og:type"]', 'content', 'book', ['meta', { property: 'og:type' }]);
    set('meta[name="twitter:card"]', 'content', 'summary_large_image', ['meta', { name: 'twitter:card' }]);
    const ld = document.createElement('script'); ld.type = 'application/ld+json';
    ld.textContent = JSON.stringify({ '@context': 'https://schema.org', '@type': 'Book', name: b.title, author: { '@type': 'Person', name: b.author }, genre: b.genre, description: desc, image: img, url, inLanguage: 'en', isAccessibleForFree: b.mono === 'free' });
    document.head.appendChild(ld);
  })();
  let det = { chapters: [], reviews: [] };
  const [dd, cfg] = await Promise.all([FR.api('book', { bookId: id }, { auth: FR.signedIn() }).catch(() => null), FRM.cfg().catch(() => ({}))]);
  if (dd) det = dd;
  if (FR.signedIn()) { if (await FRM.settle()) {} await FRM.load(); }
  const E = FR.esc, stars = FRM.stars, si = FR.signedIn(), D = FRM.data();
  const price = b.mono === 'free' ? 'Free to read' : b.mono === 'coins' ? `First ${b.free_chapters} chapters free, then ${b.coin_price} ZUBA a chapter` : `Monthly subscription: ${FR.usd(b.tier_naira || 0)} a month${b.free_chapters ? ` · first ${b.free_chapters} chapters free` : ''}`;
  const draw = () => {
    const mineBook = si && FRM.mine(b), prog = si ? FRM.progressOf(id) : null, saved = si && FRM.inLibrary(id), fol = si && FRM.following(b.author), until = si ? FRM.subUntil(id) : null, mr = si ? FRM.myReview(id) : null;
    const gate = (n) => b.mono === 'free' || n <= b.free_chapters || mineBook || (b.mono === 'coins' && FRM.unlocked(id, n)) || (b.mono === 'tier' && until);
    const startCh = prog ? Math.min(prog.chapter, Math.max(1, b.chapters)) : 1;
    const access = b.mono === 'tier' ? `<div class="note ${until ? 'ok' : ''}"><b>${until ? 'You are subscribed until ' + until.toLocaleDateString() : 'Subscribe to read every chapter'}.</b> ${until ? 'Renew any time to keep reading.' : `This story is read by monthly subscription. Pay ${FR.usd(b.tier_naira || 0)} and read every chapter for 30 days.`}${mineBook ? '' : ` <button class="btn btn-solid sm" id="bsub" style="margin-left:8px">${until ? 'Renew' : 'Subscribe'} · ${FR.usd(b.tier_naira || 0)}/month</button>`}</div>` : b.mono === 'coins' && !mineBook ? `<div class="note"><b>Pay with ZUBA, one chapter at a time.</b> Every 23 hours you can open one locked chapter free with <b>Wait for free</b>. <button class="btn btn-ghost2 sm" id="bwait" style="margin-left:8px">Wait for free</button></div>` : '';
    document.getElementById('bk-actions').innerHTML = `<a class="btn btn-solid btn-lg" href="/read/?id=${encodeURIComponent(id)}&ch=${startCh}">${prog ? 'Continue · Chapter ' + startCh : 'Start reading'}</a><button class="btn btn-ghost2 btn-lg" id="blib">${saved ? '✓ In my library' : '+ Add to library'}</button><button class="btn btn-ghost2 btn-lg" id="bshare" aria-label="Share this story">Share</button>${mineBook ? `<a class="btn btn-ghost2 btn-lg" href="/me/#a-write/book:${encodeURIComponent(id)}">Manage story</a>` : `<button class="btn btn-ghost2 btn-lg" id="bfol">${fol ? 'Following' : 'Follow author'}</button>`}<button class="btn btn-ghost2" id="bshare">Share</button>${mineBook ? '' : '<button class="btn btn-ghost2" id="bgift">Send a gift</button><button class="btn btn-ghost2" id="bvote">Vote with gems</button>'}${si ? '<button class="btn btn-ghost2" id="bdl">Download</button>' : ''}`;
    document.getElementById('bk-access').innerHTML = access;
    document.getElementById('bk-ch').innerHTML = det.chapters.length ? det.chapters.map((c) => { const ok = gate(c.n), prog2 = prog && prog.chapter === c.n; return `<a href="/read/?id=${encodeURIComponent(id)}&ch=${c.n}"><span style="color:var(--ink);font-size:14px">${ok ? '' : '🔒 '}${c.n}. ${E(c.title || 'Chapter ' + c.n)}${prog2 ? ' <span class="tag2 info">You are here</span>' : ''}</span><span>${b.mono === 'free' || c.n <= b.free_chapters ? 'Free' : ok ? 'Unlocked' : b.mono === 'coins' ? b.coin_price + ' ZUBA' : 'Subscribers'}</span></a>`; }).join('') : '<p class="empty">No chapters yet.</p>';
    const form = mineBook ? '<p class="muted">You cannot review your own story.</p>' : si ? `<form id="rvf" class="stack" style="margin-bottom:16px"><b>${mr ? 'Your review' : 'Rate this story'}</b><div class="starpick" id="sp">${[1, 2, 3, 4, 5].map((n) => `<button type="button" data-s="${n}" aria-label="${n} star${n > 1 ? 's' : ''}" class="${mr && mr.rating >= n ? 'on' : ''}">★</button>`).join('')}</div><textarea id="rvb" rows="3" maxlength="1000" placeholder="What did you think? (optional)">${E(mr ? mr.body || '' : '')}</textarea><div class="cta"><button class="btn btn-solid" type="submit">${mr ? 'Update my review' : 'Post review'}</button></div></form>` : `<p class="muted" style="margin-bottom:12px"><a href="/login/?next=${encodeURIComponent(location.pathname + location.search)}" style="color:var(--rose);font-weight:600">Log in</a> to rate and review this story.</p>`;
    document.getElementById('bk-rev').innerHTML = form + (det.reviews.length ? det.reviews.map((r) => `<div class="rev"><b>${E(r.author)}</b> <span class="stars">${stars(r.rating)}</span>${r.mine ? ' <span class="tag2 info">You</span>' : ''}<p>${E(r.body || '')}</p>${r.reply ? `<div class="reply"><b>Author reply:</b> ${E(r.reply)}</div>` : ''}</div>`).join('') : '<p class="empty">No reviews yet.</p>');
    bind(mineBook, saved, fol, mr);
  };
  main.innerHTML = `<p class="crumb"><a href="/">Home</a> / <a href="/explore/?genre=${encodeURIComponent(b.genre)}">${E(b.genre)}</a></p>
  <article class="bk"><div class="bk-cov">${FR.cover(b)}</div><div>
    <h1>${E(b.title)}</h1><p class="bk-by">by <a href="/author/?name=${encodeURIComponent(b.author)}" style="font-weight:700;color:var(--rose)">${E(b.author)}</a></p>
    <div class="facts"><span class="fact age">${b.age_rating === 'all' ? 'All ages' : E(b.age_rating || '16+')}</span><a class="fact" href="/explore/?genre=${encodeURIComponent(b.genre)}">${E(b.genre)}</a><span class="fact">${E(b.status)}</span><span class="fact">${b.chapters} chapters</span><span class="fact"></span>${b.saves ? `<span class="fact">${FR.compact(b.saves)} saved</span>` : ''}${b.votes ? `<span class="fact">💎 ${b.votes} gems</span>` : ''}${b.rating > 0 ? `<span class="fact"><span class="stars">${stars(b.rating)}</span> ${Number(b.rating).toFixed(1)}</span>` : ''}${b.is_short ? '<span class="fact">Short story</span>' : ''}</div>
    ${(b.warnings || []).length ? `<p style="font-size:13px;color:var(--muted);margin-bottom:10px">Content: ${E(b.warnings.join(', '))}</p>` : ''}
    ${(b.tags || []).length ? `<div class="chips" style="margin-bottom:10px">${b.tags.slice(0, 12).map((t) => `<a class="chip" href="/explore/?q=${encodeURIComponent(t)}">${E(t)}</a>`).join('')}</div>` : ''}
    <p class="blurb">${E(b.blurb)}</p>
    <p style="font-weight:600;color:var(--deep);margin-bottom:12px">${E(price)}</p>
    <div class="cta" id="bk-actions" style="flex-wrap:wrap"></div><div id="bk-panel"></div>
  </div></article>
  <div id="bk-access" style="margin-top:14px"></div>
  <section class="panel"><h2>Chapters</h2><div class="chlist" id="bk-ch"></div></section>
  <section class="panel"><h2>Reviews</h2><div id="bk-rev"></div></section>`;
  function bind(mineBook, saved, fol, mr) {
    const $ = (s) => document.querySelector(s), need = () => (si ? true : (FRM.needLogin(), false));
    const reload = async () => { try { det = await FR.api('book', { bookId: id }, { auth: true }); } catch {} await FRM.load(true); draw(); };
    $('#bshare').onclick = async () => { const url = location.origin + '/book/?id=' + encodeURIComponent(id), data = { title: b.title, text: 'Read "' + b.title + '" on Fictiva Read', url }; try { if (navigator.share) await navigator.share(data); else { await navigator.clipboard.writeText(url); FR.toast('Link copied'); } } catch (e) { if (e && e.name !== 'AbortError') { try { await navigator.clipboard.writeText(url); FR.toast('Link copied'); } catch (_) { FR.toast(url); } } } };
    $('#blib').onclick = async () => { if (!need()) return; if (await FRM.run('library', { bookId: id }, saved ? 'Removed from your library' : 'Added to your library')) draw(); };
    const bf = $('#bfol'); if (bf) bf.onclick = async () => { if (!need()) return; if (await FRM.run('follow', { author: b.author }, fol ? 'Unfollowed' : 'Following ' + b.author)) draw(); };
    $('#bshare').onclick = () => FRM.share(b.title + ' on Fictiva Read');
    const sub = $('#bsub'); if (sub) sub.onclick = () => (need() ? FRM.pay({ kind: 'sub', bookId: id }) : 0);
    const w = $('#bwait'); if (w) w.onclick = async () => { if (!need()) return; const r = await FRM.run('wait-free', { bookId: id }); if (r) { FR.toast('Chapter ' + r.chapter + ' is unlocked for you'); draw(); } };
    const panel = $('#bk-panel'), close = () => (panel.innerHTML = '');
    const g = $('#bgift'); if (g) g.onclick = () => {
      if (!need()) return; const gifts = cfg.gifts || [];
      panel.innerHTML = `<div class="note" style="margin-top:12px"><b>Send a gift to ${E(b.author)}</b><div class="packs" style="margin:10px 0">${gifts.length ? gifts.map((x) => `<button class="pack" data-g="${E(x.id)}"><div class="n">${E(x.name)}</div><div class="p">${x.coins} ZUBA</div></button>`).join('') : [5, 10, 20, 50].map((n) => `<button class="pack" data-t="${n}"><div class="n">${n} ZUBA</div><div class="b">Tip</div></button>`).join('')}</div><p class="muted">You have ${(D.me.coins || 0) + (D.me.bonus || 0)} ZUBA. The author earns from gifts you pay for with ZUBA you bought. <a href="#" id="gx">Close</a></p></div>`;
      $('#gx').onclick = (e) => { e.preventDefault(); close(); };
      panel.querySelectorAll('[data-g]').forEach((x) => (x.onclick = async () => { if (await FRM.run('gift', { bookId: id, giftId: x.dataset.g }, 'Gift sent. Thank you!')) close(); }));
      panel.querySelectorAll('[data-t]').forEach((x) => (x.onclick = async () => { if (await FRM.run('tip', { bookId: id, amount: +x.dataset.t }, 'Gift sent. Thank you!')) close(); }));
    };
    const v = $('#bvote'); if (v) v.onclick = () => {
      if (!need()) return;
      panel.innerHTML = `<div class="note" style="margin-top:12px"><b>Vote for ${E(b.title)}</b><p class="muted" style="margin:6px 0 10px">You have ${D.me.gems || 0} gem${D.me.gems === 1 ? '' : 's'}. Votes lift a story up the rankings. Buy gems with ZUBA or earn them by reading.</p><div class="row2">${[1, 5, 10].map((n) => `<button class="btn btn-ghost2" data-v="${n}">Vote ${n}</button>`).join('')}<button class="btn btn-ghost2" id="vbuy">Buy 1 gem · ${cfg.gemCost || 10} ZUBA</button></div><p class="muted" style="margin-top:8px"><a href="#" id="vx">Close</a></p></div>`;
      $('#vx').onclick = (e) => { e.preventDefault(); close(); };
      $('#vbuy').onclick = async () => { if (await FRM.run('buy-gems', { gems: 1 }, 'Gem added')) v.click(); };
      panel.querySelectorAll('[data-v]').forEach((x) => (x.onclick = async () => { const r = await FRM.run('gem-vote', { bookId: id, gems: +x.dataset.v }, 'Vote counted. Thank you!'); if (r) { b.votes = r.votes; close(); } }));
    };
    const dl = $('#bdl'); if (dl) dl.onclick = async () => {
      try {
        FR.toast('Preparing your download…'); let from = 1, text = `${b.title}\nby ${b.author}\n\n`, got = 0;
        for (let k = 0; k < 20; k++) { const r = await FR.api('download', { bookId: id, from, web: 1 }); (r.chapters || []).forEach((c) => { got++; text += `\n\nChapter ${c.n}${c.title ? ': ' + c.title : ''}\n\n${c.body}`; }); if (!r.next) break; from = r.next; }
        if (!got) return FR.toast('Nothing to download yet. Unlock a chapter first.');
        const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([text], { type: 'text/plain' })); a.download = b.title.replace(/[^\w ]+/g, '').trim().slice(0, 60) + '.txt'; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 4000);
        FR.toast(`${got} chapter${got === 1 ? '' : 's'} saved to your device`);
      } catch (e) { FR.toast(e.message); }
    };
    const f = $('#rvf'); if (f) {
      let rate = mr ? mr.rating : 0;
      const paint = () => f.querySelectorAll('[data-s]').forEach((x) => x.classList.toggle('on', +x.dataset.s <= rate));
      f.querySelectorAll('[data-s]').forEach((x) => (x.onclick = () => { rate = +x.dataset.s; paint(); }));
      f.onsubmit = async (e) => { e.preventDefault(); if (!rate) return FR.toast('Tap a star rating first.'); if (await FRM.run('review', { bookId: id, rating: rate, body: $('#rvb').value }, 'Thanks for your review')) reload(); };
    }
  }
  draw();
})();
