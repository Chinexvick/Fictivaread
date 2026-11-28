(async () => {
  const id = new URLSearchParams(location.search).get('id') || '';
  const main = document.getElementById('main');
  let b;
  try {
    const cat = await FR.api('catalog', {}, { auth: false });
    b = (cat.books || []).find((x) => x.id === id);
  } catch (e) { main.innerHTML = `<p class="empty">${FR.esc(e.message)}</p>`; return; }
  if (!b) { main.innerHTML = '<p class="empty">This story could not be found. <a href="/" style="color:var(--rose);font-weight:600">Back to home</a></p>'; return; }
  document.title = b.title + ' — Fictiva Read';
  let det = { chapters: [], reviews: [] };
  try { det = await FR.api('book', { bookId: id }, { auth: FR.signedIn() }); } catch {}
  const price = b.mono === 'free' ? 'Free to read' : b.mono === 'coins' ? `First ${b.free_chapters} chapters free, then ${b.coin_price} ZUBA a chapter` : 'Subscription story';
  const stars = (n) => '★'.repeat(Math.round(n)) + '☆'.repeat(5 - Math.round(n));
  main.innerHTML = `<p class="crumb"><a href="/">Home</a> / ${FR.esc(b.genre)}</p>
  <article class="bk"><div class="bk-cov">${FR.cover(b)}</div><div>
    <h1>${FR.esc(b.title)}</h1><p class="bk-by">by <b>${FR.esc(b.author)}</b></p>
    <div class="facts"><span class="fact age">${b.age_rating === 'all' ? 'All ages' : FR.esc(b.age_rating || '16+')}</span><span class="fact">${FR.esc(b.genre)}</span><span class="fact">${FR.esc(b.status)}</span><span class="fact">${b.chapters} chapters</span><span class="fact">${FR.compact(b.reads || 0)} reads</span>${b.rating > 0 ? `<span class="fact"><span class="stars">${stars(b.rating)}</span> ${Number(b.rating).toFixed(1)}</span>` : ''}${b.is_short ? '<span class="fact">Short story</span>' : ''}</div>
    ${(b.warnings || []).length ? `<p style="font-size:13px;color:var(--muted);margin-bottom:10px">Content: ${FR.esc(b.warnings.join(', '))}</p>` : ''}
    <p class="blurb">${FR.esc(b.blurb)}</p>
    <p style="font-weight:600;color:var(--deep);margin-bottom:12px">${FR.esc(price)}</p>
    <div class="cta"><a class="btn btn-solid btn-lg" href="/read/?id=${encodeURIComponent(id)}&ch=1">Start reading</a><a class="btn btn-ghost2 btn-lg" href="${FR.signedIn() ? '/me/#library' : '/login/?next=' + encodeURIComponent(location.pathname + location.search)}">${FR.signedIn() ? 'My library' : 'Log in to save'}</a></div>
  </div></article>
  <section class="panel"><h2>Chapters</h2><div class="chlist">${det.chapters.length ? det.chapters.map((c) => `<a href="/read/?id=${encodeURIComponent(id)}&ch=${c.n}"><span style="color:var(--ink);font-size:14px">${c.n}. ${FR.esc(c.title || 'Chapter ' + c.n)}</span><span>${b.mono === 'free' || c.n <= b.free_chapters ? 'Free' : b.mono === 'coins' ? b.coin_price + ' ZUBA' : 'Subscribers'}</span></a>`).join('') : '<p class="empty">No chapters yet.</p>'}</div></section>
  <section class="panel"><h2>Reviews</h2>${det.reviews.length ? det.reviews.map((r) => `<div class="rev"><b>${FR.esc(r.author)}</b> <span class="stars">${stars(r.rating)}</span><p>${FR.esc(r.body || '')}</p>${r.reply ? `<div class="reply"><b>Author reply:</b> ${FR.esc(r.reply)}</div>` : ''}</div>`).join('') : '<p class="empty">No reviews yet.</p>'}</section>`;
})();
