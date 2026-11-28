(async () => {
  const q = new URLSearchParams(location.search), id = q.get('id') || '', ch = Math.max(1, parseInt(q.get('ch') || '1', 10) || 1);
  const main = document.getElementById('main');
  let book = null;
  try { const cat = await FR.catalog(); book = (cat.books || []).find((x) => x.id === id); } catch {}
  if (!book) { main.innerHTML = '<p class="empty">Story not found.</p>'; return; }
  const nav = `<div class="rd-nav">${ch > 1 ? `<a class="btn btn-ghost2" href="?id=${encodeURIComponent(id)}&ch=${ch - 1}">← Previous</a>` : '<span></span>'}<a class="btn btn-ghost2" href="/book/?id=${encodeURIComponent(id)}">All chapters</a>${ch < book.chapters ? `<a class="btn btn-solid" href="?id=${encodeURIComponent(id)}&ch=${ch + 1}">Next →</a>` : '<span></span>'}</div>`;
  document.title = book.title + ' · Chapter ' + ch;
  if (!FR.signedIn()) {
    main.innerHTML = `<p class="crumb"><a href="/book/?id=${encodeURIComponent(id)}">${FR.esc(book.title)}</a></p><div class="lock"><h2>Log in to read</h2><p>Reading is free to start. Log in or create a free account to open this story.</p><div class="row2" style="justify-content:center"><a class="btn btn-solid" href="/login/?next=${encodeURIComponent(location.pathname + location.search)}">Log in</a><a class="btn btn-ghost2" href="/signup/">Create account</a></div></div>`;
    return;
  }
  try {
    const r = await FR.api('read', { bookId: id, chapter: ch, web: 1 }, { auth: FR.signedIn() });
    main.innerHTML = `<p class="crumb"><a href="/book/?id=${encodeURIComponent(id)}">${FR.esc(book.title)}</a></p><h1>${FR.esc(r.title || 'Chapter ' + ch)}</h1><p class="sub">Chapter ${ch} of ${book.chapters}</p><div class="txt" id="txt"></div>${nav}<section class="cm"><h2>Comments</h2><div id="cms"></div><form class="cm-form" id="cf"><input id="cb" maxlength="600" placeholder="${FR.signedIn() ? 'Share what you thought' : 'Log in to comment'}" ${FR.signedIn() ? '' : 'disabled'} autocomplete="off"><button class="btn btn-solid" ${FR.signedIn() ? '' : 'disabled'}>Post</button></form></section>`;
    document.getElementById('txt').textContent = r.body || 'This chapter is not available yet.';
    if (FR.signedIn()) FR.api('progress', { bookId: id, chapter: ch }).catch(() => {});
    let parent = null;
    const load = async () => {
      let rows = [];
      try { rows = (await FR.api('ch-comments', { bookId: id, n: ch }, { auth: FR.signedIn() })).comments || []; } catch {}
      document.getElementById('cms').innerHTML = rows.length ? rows.map((c) => `<div class="cm-item ${c.parent_id ? 're' : ''}"><b>${FR.esc(c.author)}</b><p>${FR.esc(c.body)}</p>${!c.parent_id && FR.signedIn() ? `<a href="#" data-r="${c.id}" style="font-size:12px;color:var(--rose);font-weight:600">Reply</a>` : ''}</div>`).join('') : '<p class="empty">No comments yet.</p>';
      document.querySelectorAll('[data-r]').forEach((a) => a.addEventListener('click', (e) => { e.preventDefault(); parent = +a.dataset.r; document.getElementById('cb').placeholder = 'Write a reply'; document.getElementById('cb').focus(); }));
    };
    load();
    document.getElementById('cf').addEventListener('submit', async (e) => {
      e.preventDefault();
      const i = document.getElementById('cb'), t = i.value.trim();
      if (!t) return;
      try { await FR.api('ch-comment', { bookId: id, n: ch, body: t, ...(parent ? { parentId: parent } : {}) }); i.value = ''; parent = null; i.placeholder = 'Share what you thought'; load(); } catch (er) { FR.toast(er.message); }
    });
  } catch (e) {
    if (e.status === 402) {
      const login = !FR.signedIn();
      const locked = /locked/i.test(e.message);
      main.innerHTML = `<p class="crumb"><a href="/book/?id=${encodeURIComponent(id)}">${FR.esc(book.title)}</a></p><div class="lock"><h2>${locked ? 'This chapter is locked' : 'Keep reading'}</h2><p>${FR.esc(e.message)}</p><div class="row2" style="justify-content:center">${login ? `<a class="btn btn-solid" href="/login/?next=${encodeURIComponent(location.pathname + location.search)}">Log in</a>` : locked ? '<a class="btn btn-solid" href="/me/#wallet">Get ZUBA</a>' : '<a class="btn btn-solid" href="/me/#vip">Join VIP</a>'}<a class="btn btn-ghost2" href="/#download">Get the app</a></div></div>${nav}`;
    } else main.innerHTML = `<p class="empty">${FR.esc(e.message)}</p>`;
  }
})();
