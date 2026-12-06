/* Explore: Discover, Rankings, Short stories and Search. Built from the same catalog as the app. */
(async () => {
  const main = document.getElementById('main'), E = FR.esc, enc = encodeURIComponent, q = new URLSearchParams(location.search);
  let cat; try { cat = await FR.catalog(); } catch (e) { main.innerHTML = `<p class="empty">${E(e.message)}</p>`; return; }
  const cfg = await FR.config().catch(() => ({})), all = (cat.books || []).filter((b) => !b.hidden), si = FR.signedIn();
  if (si) await FRM.load();
  const GEN = ['All', ...((cfg.genres || []).length ? cfg.genres : [...new Set(all.map((b) => b.genre))])];
  const S = { tab: q.get('tab') || (q.get('q') ? 'search' : 'discover'), genre: q.get('genre') || 'All', rank: 0, q: q.get('q') || '', mono: 'all', status: 'all', sort: 'popular' };
  const reads = (a, b) => (b.reads || 0) - (a.reads || 0), newest = (a, b) => new Date(b.created_at) - new Date(a.created_at), rated = (a, b) => (b.rating * 1000 + (b.saves || 0)) - (a.rating * 1000 + (a.saves || 0));
  const days = (b) => (Date.now() - new Date(b.created_at)) / 864e5;
  const card = (b, n) => `<a class="bcard" href="/book/?id=${enc(b.id)}"><div class="cov">${n ? `<i class="rk">${n}</i>` : ''}${FR.cover(b)}</div><h3>${E(b.title)}</h3><p>${E(b.author)}</p><span class="meta">${FR.compact(b.reads || 0)} views${b.rating > 0 ? ` · ★ ${Number(b.rating).toFixed(1)}` : ''}</span></a>`;
  const row = (title, list, more) => (list.length ? `<section class="panel"><div class="rowh"><h2>${title}</h2>${more || ''}</div><div class="hrow">${list.slice(0, 12).map((b, i) => card(b)).join('')}</div></section>` : '');
  const grid = (list, ranked) => (list.length ? `<div class="bgrid">${list.map((b, i) => card(b, ranked ? i + 1 : 0)).join('')}</div>` : '<p class="empty">No stories here yet. New stories are on the way.</p>');
  const tabs = () => `<div class="tabs">${[['discover', 'Discover'], ['fan', 'Fan fiction'], ['rank', 'Rankings'], ['short', 'Short stories'], ['search', 'Search']].map(([k, l]) => `<button data-t="${k}" class="${S.tab === k ? 'on' : ''}">${l}</button>`).join('')}</div>`;
  const genres = () => `<div class="chips gscroll">${GEN.map((g) => `<button class="chip ${S.genre === g ? 'on' : ''}" data-g="${E(g)}">${E(g)}</button>`).join('')}</div>`;
  const authorsRow = () => {
    const f = new Map((cat.followers || []).map((x) => [x.author, x.n])), by = {};
    all.forEach((b) => { by[b.author] = by[b.author] || { name: b.author, reads: 0, n: 0 }; by[b.author].reads += b.reads || 0; by[b.author].n++; });
    const top = Object.values(by).sort((a, b) => (f.get(b.name) || 0) - (f.get(a.name) || 0) || b.reads - a.reads).slice(0, 12), pe = new Map((cat.people || []).map((p) => [p.name, p]));
    return top.length ? `<section class="panel"><div class="rowh"><h2>Authors you should know</h2></div><div class="people hz">${top.map((a) => { const p = pe.get(a.name) || {}; return `<a href="/author/?name=${enc(a.name)}"><span class="avatar sm">${p.avatar && /^a[0-9a-f]{18}$/.test(p.avatar) ? `<img src="${FR.assetUrl(p.avatar)}" alt="">` : E(a.name[0].toUpperCase())}</span><span><b>${E(a.name)}</b><small>${f.get(a.name) || 0} followers · ${a.n} stor${a.n === 1 ? 'y' : 'ies'}</small></span></a>`; }).join('')}</div></section>` : '';
  };
  const longs = all.filter((b) => !b.is_short);
  const isExcl = (b) => b.exclusive || (b.slots || []).includes('exclusive');
  const views = {
    discover() {
      const cont = si ? ((FRM.data().progress || []).map((p) => ({ p, b: all.find((x) => x.id === p.book_id) })).filter((x) => x.b && x.p.chapter < x.b.chapters).sort((a, b) => new Date(b.p.updated_at) - new Date(a.p.updated_at))) : [];
      const read = new Set(si ? (FRM.data().progress || []).map((p) => p.book_id) : []), seen = si && FRM.data().progress.length ? (() => { const c = {}; FRM.data().progress.forEach((p) => { const b = all.find((x) => x.id === p.book_id); if (b) c[b.genre] = (c[b.genre] || 0) + 1; }); return Object.entries(c).sort((a, b) => b[1] - a[1])[0]; })() : null;
      const feat = all.filter((b) => b.featured), pick = all.filter((b) => b.editors_pick), excl = all.filter(isExcl), fan = all.filter((b) => b.fanfiction);
      return `${genres()}${cont.length ? `<section class="panel"><div class="rowh"><h2>Pick up where you stopped</h2></div><div class="hrow">${cont.slice(0, 8).map(({ b, p }) => `<a class="bcard" href="/read/?id=${enc(b.id)}&ch=${p.chapter}"><div class="cov">${FR.cover(b)}</div><h3>${E(b.title)}</h3><p>Continue · Chapter ${p.chapter}</p></a>`).join('')}</div></section>` : ''}
      ${row('Featured stories', feat)}${row('Trending now', [...longs].sort(reads).filter((b) => S.genre === 'All' || b.genre === S.genre))}${row('New releases', [...all].filter((b) => days(b) <= 60 && (S.genre === 'All' || b.genre === S.genre)).sort(newest))}${seen ? row('Because you read ' + E(seen[0]), longs.filter((b) => b.genre === seen[0] && !read.has(b.id)).sort(rated)) : ''}${row("Editors' picks", pick)}${row('Exclusive stories', excl)}${row('Fan fiction', fan, '<a href="?tab=fan" data-t="fan">See all</a>')}${row('Top rated', [...longs].filter((b) => b.rating > 0).sort(rated))}${row('Completed stories', longs.filter((b) => b.status === 'Completed').sort(reads))}${row('Short reads', all.filter((b) => b.is_short).sort(reads), '<a href="?tab=short" data-t="short" class="more">See all</a>')}${row('Hidden gems', longs.filter((b) => b.rating >= 4 && (b.reads || 0) < 500).sort(rated))}${authorsRow()}`;
    },
    fan() {
      const l = all.filter((b) => b.fanfiction && (S.genre === 'All' || b.genre === S.genre)).sort(newest);
      return `${genres()}<p class="lede" style="margin:6px 0 12px">Stories written by our community, set in worlds they love.</p>${l.length ? grid(l) : '<p class="empty">No fan fiction yet. Approved fan fiction shows up here.</p>'}`;
    },
    rank() {
      const sides = ['Bestsellers', 'Rising Stars', 'Completed', 'Hottest New', 'Top Rated', 'Exclusive', 'Free Reads'];
      let l = longs.filter((b) => S.genre === 'All' || b.genre === S.genre);
      l = [() => [...l].sort(reads), () => l.filter((b) => days(b) <= 60).sort(reads), () => l.filter((b) => b.status === 'Completed').sort(reads), () => [...l].sort(newest), () => [...l].sort(rated), () => l.filter(isExcl).sort(reads), () => l.filter((b) => b.mono === 'free').sort(reads)][S.rank]();
      return `${genres()}<div class="chips" style="margin-bottom:12px">${sides.map((s, i) => `<button class="chip ${S.rank === i ? 'on' : ''}" data-rk="${i}">${s}</button>`).join('')}</div>${l.length ? grid(l, true) : '<p class="empty">No ranking yet. Stories will be ranked here as readers find them.</p>'}`;
    },
    short() {
      const sh = all.filter((b) => b.is_short);
      if (!sh.length) return '<p class="empty"><b>Shorts are coming.</b> Quick, complete stories will land here.</p>';
      const au = {}; sh.forEach((b) => (au[b.author] = (au[b.author] || 0) + (b.reads || 0)));
      return `${row('Top trending', [...sh].sort(reads))}${row('New arrivals', [...sh].sort(newest))}${row('Hottest new', [...sh].filter((b) => days(b) <= 30).sort(reads))}${row('Handpicked shorts', [...sh].sort(rated))}<section class="panel"><div class="rowh"><h2>Hot authors</h2></div><div class="people hz">${Object.entries(au).sort((a, b) => b[1] - a[1]).slice(0, 10).map(([n]) => `<a href="/author/?name=${enc(n)}"><span class="avatar sm">${E(n[0].toUpperCase())}</span><span><b>${E(n)}</b></span></a>`).join('')}</div></section><p class="note"><b>Read every short story.</b> Short Story Membership gives unlimited short stories with no ZUBA. <a href="/me/#vip">See plans</a></p>`;
    },
    search() {
      const t = S.q.trim().toLowerCase();
      let l = all.filter((b) => (S.genre === 'All' || b.genre === S.genre) && (S.mono === 'all' || b.mono === S.mono) && (S.status === 'all' || b.status === S.status) && (!t || [b.title, b.author, b.genre, b.blurb, ...(b.tags || [])].join(' ').toLowerCase().includes(t)));
      l = l.sort(S.sort === 'new' ? newest : S.sort === 'rated' ? rated : reads);
      const opt = (id, arr, v) => `<select id="${id}">${arr.map(([a, b]) => `<option value="${a}" ${a === v ? 'selected' : ''}>${b}</option>`).join('')}</select>`;
      const authors = t ? [...new Set(all.filter((b) => b.author.toLowerCase().includes(t)).map((b) => b.author))].slice(0, 6) : [];
      return `<form id="sf" class="cm-form"><input id="sq" type="search" maxlength="80" placeholder="Search stories, authors, tags" value="${E(S.q)}" autocomplete="off"><button class="btn btn-solid">Search</button></form><div class="filters">${opt('fm', [['all', 'Any access'], ['free', 'Free'], ['coins', 'ZUBA'], ['tier', 'Subscription']], S.mono)}${opt('fs', [['all', 'Any status'], ['Ongoing', 'Ongoing'], ['Completed', 'Completed']], S.status)}${opt('fo', [['popular', 'Most read'], ['new', 'Newest'], ['rated', 'Top rated']], S.sort)}</div>${genres()}${authors.length ? `<p class="muted" style="margin:8px 0">Authors: ${authors.map((a) => `<a href="/author/?name=${enc(a)}" style="color:var(--rose);font-weight:600">${E(a)}</a>`).join(' · ')}</p>` : ''}<p class="muted" style="margin:8px 0">${l.length} stor${l.length === 1 ? 'y' : 'ies'}</p>${l.length ? grid(l) : '<div class="empty"><b>No stories found.</b> Try another word or clear a filter.</div>'}`;
    },
  };
  const draw = () => {
    document.title = { discover: 'Discover stories', fan: 'Fan fiction', rank: 'Story rankings', short: 'Short stories', search: 'Search stories' }[S.tab] + ' | Fictiva Read';
    main.innerHTML = `<p class="crumb"><a href="/">Home</a> / Explore</p><h1>Explore</h1>${tabs()}<div id="ex">${views[S.tab]()}</div>`;
    main.querySelectorAll('[data-t]').forEach((b) => (b.onclick = (e) => { e.preventDefault(); S.tab = b.dataset.t; history.replaceState(null, '', '?tab=' + S.tab); draw(); }));
    main.querySelectorAll('[data-g]').forEach((b) => (b.onclick = () => { S.genre = b.dataset.g; draw(); }));
    main.querySelectorAll('[data-rk]').forEach((b) => (b.onclick = () => { S.rank = +b.dataset.rk; draw(); }));
    const sf = document.getElementById('sf'); if (sf) {
      sf.onsubmit = (e) => { e.preventDefault(); S.q = document.getElementById('sq').value; draw(); };
      [['fm', 'mono'], ['fs', 'status'], ['fo', 'sort']].forEach(([i, k]) => (document.getElementById(i).onchange = (e) => { S[k] = e.target.value; draw(); }));
    }
  };
  draw();
})();
