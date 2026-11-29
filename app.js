/* Fictiva Read web: home page, real books from the live catalog. */
(async () => {
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const STORES = { play: '', apple: '' };
  const APK_URL = '';
  let books = [], CFG = {};
  try {
    const [cat, cfg] = await Promise.all([FR.catalog(), FR.config()]);
    CFG = cfg || {};
    books = (cat.books || []).filter((b) => b.chapters > 0).map((b) => ({ id: b.id, title: b.title, author: b.author, genre: b.genre, blurb: b.blurb, reads: Number(b.reads) || 0, status: b.status || 'Ongoing', is_short: !!b.is_short, tags: (b.tags && b.tags.length ? b.tags : [b.genre]).map(String), cover: b.cover_asset ? FR.assetUrl(b.cover_asset) : '', rating: Number(b.rating) || 0, age: b.age_rating }));
  } catch (e) { /* shows an empty state below */ }
  const fmt = (n) => (n >= 1e6 ? (n / 1e6).toFixed(1) + 'M' : n >= 1e3 ? (n / 1e3).toFixed(1) + 'K' : '' + n) + ' views';

  /* ---------- generated covers (original art, no third-party images) ---------- */
  const PAL = [['#7A1238', '#D23B74', '#F2C46A'], ['#1b2a49', '#4a6fa5', '#F2C46A'], ['#2d1b3d', '#8e44ad', '#f5b7e0'], ['#0f3d3e', '#2a9d8f', '#f4d58d'], ['#3b0f0f', '#c0392b', '#f7d9a8'], ['#1f2a1f', '#5b8c5a', '#f0e6c8'], ['#2b2d42', '#ef476f', '#ffd166'], ['#40220f', '#c97b3f', '#fbe3b9']];
  const hash = (s) => { let h = 7; for (const c of s) h = (h * 31 + c.charCodeAt(0)) >>> 0; return h; };
  const wrap = (t) => { const w = t.split(' '), L = []; let l = ''; w.forEach((x) => { if ((l + ' ' + x).trim().length > 12 && l) { L.push(l); l = x; } else l = (l + ' ' + x).trim(); }); L.push(l); return L.slice(0, 4); };
  const motif = (m, p) => ({
    0: `<circle cx="140" cy="86" r="48" fill="${p[2]}" opacity=".9"/><circle cx="124" cy="76" r="44" fill="${p[0]}"/>`,
    1: `<path d="M-10 250 80 120l40 60 50-90 50 160z" fill="${p[1]}" opacity=".55"/><path d="M-10 290 60 200l50 50 60-80 50 130z" fill="${p[2]}" opacity=".25"/>`,
    2: `<g transform="translate(100 96)" fill="${p[2]}" opacity=".85"><circle r="12"/><circle r="32" fill="none" stroke="${p[2]}" stroke-width="5"/><circle r="52" fill="none" stroke="${p[1]}" stroke-width="5" opacity=".7"/><circle r="72" fill="none" stroke="${p[1]}" stroke-width="3" opacity=".4"/></g>`,
    3: `<g fill="${p[2]}">${[[40, 60, 3], [160, 40, 2], [120, 100, 4], [60, 130, 2], [170, 140, 3], [90, 40, 2]].map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}"/>`).join('')}</g><path d="M100 40l8 22 22 8-22 8-8 22-8-22-22-8 22-8z" fill="${p[2]}" opacity=".9"/>`,
    4: `<g fill="none" stroke="${p[2]}" opacity=".6">${[30, 60, 90, 120].map((r, i) => `<circle cx="100" cy="300" r="${r + 60}" stroke-width="${4 - i * .6}"/>`).join('')}</g>`,
    5: `<g stroke="${p[2]}" stroke-width="4" opacity=".55">${[0, 1, 2, 3, 4, 5].map((i) => `<path d="M${-20 + i * 46} 0l60 150"/>`).join('')}</g>`,
  }[m]);
  const coverSVG = (b) => {
    const h = hash(b.id + b.title), p = PAL[h % PAL.length], L = wrap(b.title), fs = L.length <= 2 ? 25 : L.length === 3 ? 21 : 18;
    const y0 = 178 - ((L.length - 1) * fs * 1.15) / 2;
    return `<svg class="cv" viewBox="0 0 200 300" role="img" aria-label="${esc(b.title)} cover"><defs><linearGradient id="g${h}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${p[0]}"/><stop offset="1" stop-color="${p[1]}"/></linearGradient></defs><rect width="200" height="300" fill="url(#g${h})"/>${motif((h >> 3) % 6, p)}<rect width="200" height="300" fill="#000" opacity=".12"/><text x="100" y="26" class="ct" font-size="8" letter-spacing="2.5" fill="${p[2]}" text-anchor="middle">${esc(b.genre.toUpperCase())}</text><text class="cn" text-anchor="middle" fill="#fff" font-size="${fs}">${L.map((t, i) => `<tspan x="100" y="${y0 + i * fs * 1.15}">${esc(t)}</tspan>`).join('')}</text><path d="M72 252h56" stroke="${p[2]}" stroke-width="1.5"/><text x="100" y="274" class="ca" font-size="11" fill="#fff" text-anchor="middle" opacity=".92">${esc(b.author)}</text></svg>`;
  };
  const cover = (b) => (b.cover ? `<img class="cv" src="${b.cover}" alt="${esc(b.title)} cover" loading="lazy" width="200" height="300">` : coverSVG(b));

  /* ---------- cards ---------- */
  const href = (b) => `/book/?id=${encodeURIComponent(b.id)}`;
  const tag = (b) => `<span class="gtag">${esc(b.tags[0])}</span>`;
  const meta = (b) => `<span>${fmt(b.reads)}</span><span>${esc(b.status)}</span>`;
  const popular = (b) => `<a class="pop" href="${href(b)}"><div class="cov">${cover(b)}</div><div class="pi"><h3>${esc(b.title)}</h3><p class="by">${tag(b)}<i>·</i>${esc(b.author)}</p><p class="bl">${esc(b.blurb)}</p><p class="mt">${meta(b)}</p></div></a>`;
  const tile = (b) => `<a class="tile" href="${href(b)}"><div class="cov">${cover(b)}</div><h3>${esc(b.title)}</h3><p class="au">${esc(b.author)}</p><p class="tg">${b.tags.slice(0, 2).map((t) => `<span>${esc(t)}</span>`).join('')}</p><p class="st"><b>★ ${(Number(b.rating)||0).toFixed(1)}</b><span>${fmt(b.reads)}</span></p></a>`;
  const listcard = (b) => `<a class="pop sm" href="${href(b)}"><div class="cov">${cover(b)}</div><div class="pi"><h3>${esc(b.title)}</h3><p class="by">${tag(b)}<i>·</i>${esc(b.author)}</p><p class="bl">${esc(b.blurb)}</p><p class="mt">${meta(b)}</p></div></a>`;

  const by = (g) => books.filter((b) => b.genre === g).sort((a, b) => b.reads - a.reads).slice(0, 6);
  const head = (t, id, more = true) => `<div class="sec-h"><h2 id="${id || ''}">${t}</h2>${more ? '<a class="more" href="/explore/">More <svg viewBox="0 0 24 24"><path d="M5 12h14m-5-5 5 5-5 5"/></svg></a>' : ''}</div>`;

  const sorted = [...books].sort((x, y) => y.reads - x.reads);
  const newest = [...books].reverse();
  const top = sorted.slice(0, 6);
  const podium = [sorted[1], sorted[0], sorted[2]].filter(Boolean);
  const trendList = sorted.slice(3, 7);
  const rising = newest.slice(0, 5);
  const GENRES = [...new Set(books.map((x) => x.genre))].sort();
  const ROWS = GENRES.map((g) => [g, () => by(g), 'grid', g]).concat(books.some((x) => x.is_short) ? [['Short Stories', () => sorted.filter((x) => x.is_short).slice(0, 6), 'list', 'Short Stories']] : []);
  const ribbon = ['2nd', '1st', '3rd'];
  const app = $('#app');
  app.innerHTML = `
  ${books.length ? '' : '<section class="sec"><div class="wrap"><p class="none" style="padding:60px 0;text-align:center">Stories are loading. Refresh in a moment.</p></div></section>'}
  <section class="sec reveal" id="popular"><div class="wrap">${head('Popular', 'pop-h')}<div class="pop-grid">${top.map(popular).join('')}</div></div></section>
  <section class="sec tr-sec" id="trending"><div class="wrap two">
    <div class="reveal">${head('Trending')}
      <div class="podium">${podium.map((b, i) => `<a class="pd p${i}" href="${href(b)}"><div class="cov">${cover(b)}</div><span class="rib r${i}">${ribbon[i]}</span><h3>${esc(b.title)}</h3><p class="g">${esc(b.genre)}</p><p class="au">${esc(b.author)}</p><p class="bl">${esc(b.blurb)}</p></a>`).join('')}</div>
      <ul class="tlist">${trendList.map((b) => `<li><a href="${href(b)}">${esc(b.title)}<span>${esc(b.genre)}</span></a></li>`).join('')}</ul>
    </div>
    <div class="reveal d1" id="rising"><div class="sec-h"><h2>Rising</h2></div><ol class="rise">${rising.map((b, i) => `<li><a href="${href(b)}"><b class="n n${i}">${i + 1}</b><div class="cov">${cover(b)}</div><div><h3>${esc(b.title)}</h3><p>${tag(b)}<i>·</i>${esc(b.author)}</p><p class="v">${fmt(b.reads)}</p></div></a></li>`).join('')}</ol></div>
  </div></section>
  <div id="genres"></div>
  ${ROWS.map(([title, get, kind, chip], i) => `<section class="sec g ${kind === 'list' ? 'alt' : ''} reveal" id="g-${chip.replace(/[^A-Za-z]/g, '')}"><div class="wrap">${head(title)}${kind === 'list' ? `<div class="pop-grid">${get().map(listcard).join('')}</div>` : `<div class="row">${get().map(tile).join('')}</div>`}</div></section>`).join('')}
  <section class="sec search-res" id="results" hidden><div class="wrap">${head('Search results', 'res-h', false)}<div class="row wrapped" id="res"></div></div></section>`;

  /* hero and banner covers use real books */
  if (books.length >= 3) $$('.sl-art, .fan').forEach((box, bi) => $$('img.c', box).forEach((im, i) => { const b = sorted[(bi * 3 + i) % sorted.length]; const d = document.createElement('div'); d.className = im.className; d.innerHTML = cover(b); im.replaceWith(d); }));

  /* ---------- chips ---------- */
  const chips = $('#chips');
  chips.innerHTML = ['All', ...GENRES].map((g, i) => `<button class="chip ${i ? '' : 'on'}" data-g="${g}">${g}</button>`).join('');
  chips.addEventListener('click', (e) => {
    const b = e.target.closest('.chip'); if (!b) return;
    $$('.chip', chips).forEach((c) => c.classList.toggle('on', c === b));
    const id = b.dataset.g === 'All' ? '#popular' : '#g-' + b.dataset.g.replace(/[^A-Za-z]/g, '');
    const el = $(id); if (el) scrollTo({ top: el.getBoundingClientRect().top + scrollY - 128, behavior: 'smooth' });
  });
  $$('a[href^="#g-"]').forEach((a) => a.addEventListener('click', (e) => { e.preventDefault(); const el = $(a.getAttribute('href')); if (el) scrollTo({ top: el.getBoundingClientRect().top + scrollY - 128, behavior: 'smooth' }); }));

  /* ---------- hero carousel ---------- */
  const slides = $$('.slide'), dots = $('#dots'); let cur = 0, timer;
  dots.innerHTML = slides.map((_, i) => `<button role="tab" aria-label="Slide ${i + 1}" class="${i ? '' : 'on'}"></button>`).join('');
  const go = (i) => { cur = (i + slides.length) % slides.length; slides.forEach((s, k) => s.classList.toggle('on', k === cur)); $$('button', dots).forEach((d, k) => d.classList.toggle('on', k === cur)); };
  const play = () => { clearInterval(timer); if (!matchMedia('(prefers-reduced-motion: reduce)').matches) timer = setInterval(() => go(cur + 1), 5500); };
  dots.addEventListener('click', (e) => { const i = $$('button', dots).indexOf(e.target.closest('button')); if (i >= 0) { go(i); play(); } });
  let sx = 0; const hero = $('.hero');
  hero.addEventListener('touchstart', (e) => (sx = e.touches[0].clientX), { passive: true });
  hero.addEventListener('touchend', (e) => { const d = e.changedTouches[0].clientX - sx; if (Math.abs(d) > 40) { go(cur + (d < 0 ? 1 : -1)); play(); } });
  play();

  /* ---------- header, menu, search, toast ---------- */
  const top_ = $('#top'), burger = $('#burger'), nav = $('#nav');
  addEventListener('scroll', () => top_.classList.toggle('sc', scrollY > 8), { passive: true });
  burger.addEventListener('click', () => { const o = nav.classList.toggle('open'); burger.setAttribute('aria-expanded', o); });
  nav.addEventListener('click', (e) => { if (e.target.closest('a')) { nav.classList.remove('open'); burger.setAttribute('aria-expanded', false); } });
  const SOC = { facebook: 'f', x: 'X', instagram: 'IG', tiktok: 'TT', youtube: 'YT', whatsapp: 'WA', telegram: 'TG', discord: 'DC', linkedin: 'in', website: 'www' };
  const socBox = $('#soc'), socs = (CFG.social || []).filter((x) => FR.safeUrl(x.url));
  if (socBox) { socBox.innerHTML = socs.map((x) => `<a href="${esc(FR.safeUrl(x.url))}" target="_blank" rel="noopener noreferrer" aria-label="${esc(x.id)}">${esc(SOC[x.id] || '·')}</a>`).join(''); if (!socs.length) { const b = socBox.previousElementSibling; if (b && b.tagName === 'B') b.remove(); socBox.remove(); } }
  if (FR.signedIn()) { const l = document.querySelector('.tools .btn-solid'); if (l) { l.textContent = 'My account'; l.href = '/me/'; } }
  $('#yr').textContent = new Date().getFullYear();
  const toast = $('#toast'); let tt;
  const say = (m) => { toast.textContent = m; toast.classList.add('on'); clearTimeout(tt); tt = setTimeout(() => toast.classList.remove('on'), 2800); };
  $$('[data-store]').forEach((a) => a.addEventListener('click', (e) => { const u = STORES[a.dataset.store]; if (u) { a.href = u; return; } e.preventDefault(); say('Coming soon to the ' + (a.dataset.store === 'play' ? 'Play Store' : 'App Store') + '.'); }));
  $$('a[href$="FictivaRead.apk"]').forEach((a) => a.addEventListener('click', (e) => { if (APK_URL) { a.href = APK_URL; return; } e.preventDefault(); say('The Android download is being prepared.'); }));
  $$('.lib,.f-col a[href="#"]').forEach((a) => a.addEventListener('click', (e) => { if (a.getAttribute('href') === '#') e.preventDefault(); }));

  const q = $('#q'), res = $('#results'), resRow = $('#res');
  q.addEventListener('input', () => {
    const t = q.value.trim().toLowerCase();
    if (t.length < 2) { res.hidden = true; return; }
    const hits = books.filter((b) => (b.title + ' ' + b.author + ' ' + b.genre + ' ' + b.tags.join(' ')).toLowerCase().includes(t)).slice(0, 12);
    resRow.innerHTML = hits.length ? hits.map(tile).join('') : '<p class="none">No books found.</p>';
    res.hidden = false;
  });
  q.addEventListener('keydown', (e) => { if (e.key === 'Enter' && !res.hidden) scrollTo({ top: res.getBoundingClientRect().top + scrollY - 90, behavior: 'smooth' }); });

  /* ---------- reveal on scroll ---------- */
  const io = new IntersectionObserver((es) => es.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } }), { threshold: 0.08, rootMargin: '0px 0px -4% 0px' });
  $$('.reveal').forEach((el) => io.observe(el));
})();
