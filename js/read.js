(async () => {
  const q = new URLSearchParams(location.search), id = q.get('id') || '', ch = Math.max(1, parseInt(q.get('ch') || '1', 10) || 1);
  const main = document.getElementById('main'), E = FR.esc, enc = encodeURIComponent;
  let book = null;
  try { const cat = await FR.catalog(); book = (cat.books || []).find((x) => x.id === id); } catch {}
  if (!book) { main.innerHTML = '<p class="empty">Story not found.</p>'; return; }
  document.title = book.title + ' · Chapter ' + ch;
  const back = `/book/?id=${enc(id)}`, here = location.pathname + location.search;
  const link = (c) => `?id=${enc(id)}&ch=${c}`;
  if (!FR.signedIn()) {
    main.innerHTML = `<p class="crumb"><a href="${back}">${E(book.title)}</a></p><div class="lock"><h2>Log in to read</h2><p>Reading is free to start. Log in or create a free account to open this story.</p><div class="row2" style="justify-content:center"><a class="btn btn-solid" href="/login/?next=${enc(here)}">Log in</a><a class="btn btn-ghost2" href="/signup/">Create account</a></div></div>`;
    return;
  }
  await FRM.settle();
  const [D, cfg] = await Promise.all([FRM.load(), FRM.cfg().catch(() => ({}))]);
  const nav = `<div class="rd-nav">${ch > 1 ? `<a class="btn btn-ghost2" href="${link(ch - 1)}">← Previous</a>` : '<span></span>'}<a class="btn btn-ghost2" href="${back}">All chapters</a>${ch < book.chapters ? `<a class="btn btn-solid" href="${link(ch + 1)}">Next →</a>` : '<span></span>'}</div>`;
  const mineBook = FRM.mine(book);

  /* ---- reading settings, kept on this device ---- */
  const S = Object.assign({ size: 18, font: 'serif', theme: 'light', gap: 1.8 }, (() => { try { return JSON.parse(localStorage.getItem('fr_read') || '{}'); } catch { return {}; } })());
  const save = () => { try { localStorage.setItem('fr_read', JSON.stringify(S)); } catch {} };
  const apply = () => {
    document.body.classList.remove('th-light', 'th-sepia', 'th-dark'); document.body.classList.add('th-' + S.theme);
    const t = document.getElementById('txt'); if (t) { t.style.fontSize = S.size + 'px'; t.style.lineHeight = S.gap; t.style.fontFamily = S.font === 'serif' ? 'Georgia, "Times New Roman", serif' : 'Inter, system-ui, sans-serif'; }
  };
  const settings = () => `<div class="rd-set" id="rset" hidden><div><b>Text size</b><div class="seg"><button data-sz="-1" aria-label="Smaller">A−</button><span>${S.size}</span><button data-sz="1" aria-label="Larger">A+</button></div></div><div><b>Font</b><div class="seg"><button data-f="serif" class="${S.font === 'serif' ? 'on' : ''}">Serif</button><button data-f="sans" class="${S.font === 'sans' ? 'on' : ''}">Sans</button></div></div><div><b>Theme</b><div class="seg">${['light', 'sepia', 'dark'].map((t) => `<button data-th="${t}" class="${S.theme === t ? 'on' : ''}">${t[0].toUpperCase() + t.slice(1)}</button>`).join('')}</div></div><div><b>Spacing</b><div class="seg">${[['1.5', 'Tight'], ['1.8', 'Normal'], ['2.2', 'Wide']].map(([v, l]) => `<button data-gap="${v}" class="${String(S.gap) === v ? 'on' : ''}">${l}</button>`).join('')}</div></div></div>`;
  const bindSettings = () => {
    const rs = document.getElementById('rset'); if (!rs) return;
    const rerender = () => { const open = !rs.hidden; rs.outerHTML = settings(); const n = document.getElementById('rset'); n.hidden = !open; bindSettings(); apply(); };
    rs.querySelectorAll('[data-sz]').forEach((b) => (b.onclick = () => { S.size = Math.min(30, Math.max(14, S.size + +b.dataset.sz * 2)); save(); rerender(); }));
    rs.querySelectorAll('[data-f]').forEach((b) => (b.onclick = () => { S.font = b.dataset.f; save(); rerender(); }));
    rs.querySelectorAll('[data-th]').forEach((b) => (b.onclick = () => { S.theme = b.dataset.th; save(); rerender(); }));
    rs.querySelectorAll('[data-gap]').forEach((b) => (b.onclick = () => { S.gap = +b.dataset.gap; save(); rerender(); }));
  };

  try {
    const r = await FR.api('read', { bookId: id, chapter: ch, web: 1 }, { auth: true });
    const saved = FRM.inLibrary(id), react = [['love', '❤️'], ['fire', '🔥'], ['cry', '😢'], ['shock', '😮'], ['laugh', '😂']];
    main.innerHTML = `<p class="crumb"><a href="${back}">${E(book.title)}</a> · <a href="/author/?name=${enc(book.author)}">${E(book.author)}</a></p><h1>${E(r.title || 'Chapter ' + ch)}</h1><p class="sub">Chapter ${ch} of ${book.chapters}</p>
    <div class="rd-tools"><button class="btn btn-ghost2 sm" id="tset">Aa Settings</button><button class="btn btn-ghost2 sm" id="tlis">🎧 Listen</button><button class="btn btn-ghost2 sm" id="tlib">${saved ? '✓ In library' : '+ Library'}</button><button class="btn btn-ghost2 sm" id="tshare">Share</button>${mineBook ? '' : '<button class="btn btn-ghost2 sm" id="tgift">Gift</button>'}</div>
    ${settings()}<div id="lis" class="listen" hidden></div><div id="gift"></div>
    <div class="txt" id="txt"></div>
    <div class="reacts" id="rx" aria-label="React to this chapter">${react.map(([k, e]) => `<button data-rx="${k}" aria-label="${k}">${e}<small>0</small></button>`).join('')}</div>
    ${nav}<section class="cm"><h2>Comments</h2><div id="cms"></div><form class="cm-form" id="cf"><input id="cb" maxlength="600" placeholder="Share what you thought" autocomplete="off"><button class="btn btn-solid">Post</button></form></section>`;
    document.getElementById('txt').textContent = r.body || 'This chapter is not available yet.'; apply(); bindSettings();
    document.getElementById('tset').onclick = () => { const s = document.getElementById('rset'); s.hidden = !s.hidden; };
    FR.api('progress', { bookId: id, chapter: ch }).catch(() => {});
    document.getElementById('tshare').onclick = () => FRM.share(book.title + ' · Chapter ' + ch, location.origin + back);
    document.getElementById('tlib').onclick = async function () { if (await FRM.run('library', { bookId: id })) { const on = FRM.inLibrary(id); this.textContent = on ? '✓ In library' : '+ Library'; FR.toast(on ? 'Added to your library' : 'Removed from your library'); } };

    /* reactions */
    let rx = r.reactions || [];
    const paintRx = () => document.querySelectorAll('[data-rx]').forEach((b) => { const x = rx.find((y) => y.emoji === b.dataset.rx); b.querySelector('small').textContent = x ? x.n : 0; b.classList.toggle('on', !!(x && x.mine)); });
    paintRx();
    document.querySelectorAll('[data-rx]').forEach((b) => (b.onclick = async () => { try { await FR.api('react', { bookId: id, chapter: ch, emoji: b.dataset.rx }); const x = await FR.api('read', { bookId: id, chapter: ch, web: 1 }); rx = x.reactions || []; paintRx(); } catch (e) { FR.toast(e.message); } }));

    /* gifts */
    const gb = document.getElementById('tgift'); if (gb) gb.onclick = () => {
      const box = document.getElementById('gift'); if (box.innerHTML) { box.innerHTML = ''; return; }
      const gifts = cfg.gifts || [];
      box.innerHTML = `<div class="note"><b>Send a gift to ${E(book.author)}</b><div class="packs" style="margin:10px 0">${gifts.length ? gifts.map((x) => `<button class="pack" data-g="${E(x.id)}"><div class="n">${E(x.name)}</div><div class="p">${x.coins} ZUBA</div></button>`).join('') : [5, 10, 20, 50].map((n) => `<button class="pack" data-t="${n}"><div class="n">${n} ZUBA</div></button>`).join('')}</div></div>`;
      box.querySelectorAll('[data-g]').forEach((x) => (x.onclick = async () => { if (await FRM.run('gift', { bookId: id, giftId: x.dataset.g }, 'Gift sent. Thank you!')) box.innerHTML = ''; }));
      box.querySelectorAll('[data-t]').forEach((x) => (x.onclick = async () => { if (await FRM.run('tip', { bookId: id, amount: +x.dataset.t }, 'Gift sent. Thank you!')) box.innerHTML = ''; }));
    };

    /* narration */
    const lb = document.getElementById('tlis'); lb.onclick = async () => {
      const box = document.getElementById('lis'); if (!box.hidden) { box.hidden = true; if (box._a) box._a.pause(); return; }
      box.hidden = false; box.innerHTML = '<p class="muted">Getting the narrators ready…</p>';
      let vs = { ready: false, voices: [] }; try { vs = await FR.api('tts-voices', {}); } catch {}
      if (!vs.ready || !vs.voices.length) { box.innerHTML = '<p class="muted">Narration is not available yet. It is coming soon.</p>'; return; }
      box.innerHTML = `<div class="row2"><select id="lv">${vs.voices.map((v) => `<option value="${v.i}">${E(v.name)}${v.tag ? ' · ' + E(v.tag) : ''}</option>`).join('')}</select><button class="btn btn-solid sm" id="lp">▶ Play</button><button class="btn btn-ghost2 sm" id="lx">Stop</button></div><p class="muted" id="ls" style="margin-top:6px"></p>`;
      let a = null, part = 0, on = false;
      const status = (t) => (document.getElementById('ls').textContent = t);
      const play = async () => {
        if (!on) return; status(part ? `Narrating, part ${part + 1}…` : 'Preparing the narration…');
        try {
          const t = await FR.api('tts', { bookId: id, chapter: ch, voice: +document.getElementById('lv').value, part, web: 1 });
          if (t.done || !t.audio) { on = false; status('Finished.'); document.getElementById('lp').textContent = '▶ Play'; return; }
          const bin = atob(t.audio), u8 = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u8[i] = bin.charCodeAt(i);
          a = new Audio(URL.createObjectURL(new Blob([u8], { type: 'audio/mpeg' }))); box._a = a;
          a.onended = () => { part++; play(); }; a.onerror = () => { on = false; status('Could not play this part.'); }; await a.play(); status(`Narrating, part ${part + 1} of ${t.parts}`);
        } catch (e) { on = false; status(e.message); document.getElementById('lp').textContent = '▶ Play'; }
      };
      document.getElementById('lp').onclick = function () { if (on) { on = false; if (a) a.pause(); this.textContent = '▶ Play'; status('Paused.'); } else { on = true; this.textContent = '⏸ Pause'; if (a && a.paused && a.currentTime > 0 && !a.ended) a.play(); else play(); } };
      document.getElementById('lx').onclick = () => { on = false; part = 0; if (a) { a.pause(); a = null; } document.getElementById('lp').textContent = '▶ Play'; status('Stopped.'); };
    };

    /* comments */
    let parent = null;
    const load = async () => {
      let rows = [];
      try { rows = (await FR.api('ch-comments', { bookId: id, n: ch }, { auth: true })).comments || []; } catch {}
      document.getElementById('cms').innerHTML = rows.length ? rows.map((c) => `<div class="cm-item ${c.parent_id ? 're' : ''}"><b>${E(c.author)}</b>${c.mine ? ' <span class="tag2 info">You</span>' : ''}<p>${E(c.body)}</p>${!c.parent_id ? `<a href="#" data-r="${c.id}" style="font-size:12px;color:var(--rose);font-weight:600">Reply</a>` : ''}</div>`).join('') : '<p class="empty">No comments yet.</p>';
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
    if (e.status === 402) { lockPage(e.message); } else main.innerHTML = `<p class="empty">${E(e.message)}</p>`;
  }

  /* ---- a locked chapter: every way to open it, same as the app ---- */
  function lockPage(msg) {
    const m = (D && D.me) || {}, coins = (m.coins || 0) + (m.bonus || 0), price = book.coin_price || 20, until = FRM.subUntil(id);
    const loginNeeded = /log in/i.test(msg);
    const opts = [];
    if (!loginNeeded) {
      if (book.mono === 'coins') {
        opts.push(`<button class="btn btn-solid btn-lg" id="lu">Unlock this chapter · ${price} ZUBA</button>`);
        opts.push(`<button class="btn btn-ghost2 btn-lg" id="lw">Wait for free (one chapter every 23 hours)</button>`);
        if (coins < price) opts.push('<a class="btn btn-ghost2 btn-lg" href="/me/#wallet">Get ZUBA</a>');
      }
      if (book.mono === 'tier') opts.push(`<button class="btn btn-solid btn-lg" id="ls">${until ? 'Renew' : 'Subscribe'} · ${FR.usd(book.tier_naira || 0)} a month</button>`);
      if (book.is_short) opts.push('<a class="btn btn-ghost2 btn-lg" href="/me/#vip">Short Story Membership</a>');
      if (!(book.mono === 'tier')) opts.push('<a class="btn btn-ghost2 btn-lg" href="/me/#vip">Go VIP</a>');
    } else opts.push(`<a class="btn btn-solid btn-lg" href="/login/?next=${enc(here)}">Log in</a>`);
    main.innerHTML = `<p class="crumb"><a href="${back}">${E(book.title)}</a></p><div class="lock"><h2>${/locked/i.test(msg) ? 'This chapter is locked' : 'Keep reading'}</h2><p>${E(msg)}</p>${!loginNeeded ? `<p class="muted" style="margin-top:8px">${book.mono === 'coins' ? `You have ${coins} ZUBA.` : book.mono === 'tier' ? 'This story is read by monthly subscription.' : ''}</p>` : ''}<div class="stack" style="margin-top:14px;align-items:center">${opts.join('')}</div></div>`;
    const go = async (action, body, ok) => { try { await FR.api(action, body); FR.toast(ok); location.reload(); } catch (e) { FR.toast(e.message); } };
    const lu = document.getElementById('lu'); if (lu) lu.onclick = () => go('unlock', { bookId: id, chapter: ch }, 'Chapter unlocked');
    const lw = document.getElementById('lw'); if (lw) lw.onclick = async () => { try { const r = await FR.api('wait-free', { bookId: id }); FR.toast('Chapter ' + r.chapter + ' is free for you'); location.href = link(r.chapter); } catch (e) { FR.toast(e.message); } };
    const ls = document.getElementById('ls'); if (ls) ls.onclick = () => FRM.pay({ kind: 'sub', bookId: id });
  }
})();
