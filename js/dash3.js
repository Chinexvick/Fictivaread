/* Groups (chat), the per-book writing calendar and Favorites. Same data and rules as the app. */
window.FRDash3 = (ctx, X) => {
  const { FR, E, A, author, show } = ctx;
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const fmt = (n) => Number(n || 0).toLocaleString('en-US');
  let timer = null;
  const stop = () => { if (timer) { clearInterval(timer); timer = null; } };
  const tint = (s) => ['#8E2F55', '#5B3FA0', '#1F7A8C', '#B5651D', '#2E7D5B', '#A23B72'][((s || '?').charCodeAt(0) + (s || '').length) % 6];
  const gav = (name, size = 46) => `<span class="gav" style="width:${size}px;height:${size}px;background:${tint(name)};font-size:${Math.round(size * 0.42)}px">${E((name || '?')[0].toUpperCase())}</span>`;
  const hhmm = (iso) => { const t = new Date(iso); return isNaN(t) ? '' : t.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' }); };
  const G = { tab: 'mine', q: '', list: [], reply: null, msgs: [], last: 0, group: null, me: null };

  /* ---------- groups ---------- */
  const groupList = async () => { const r = await A('groups', {}); G.list = r.items || []; };
  const rowHtml = (g) => `<a class="grow" href="#groups/${g.id}" data-g="${g.id}" data-joined="${g.joined ? 1 : 0}">${gav(g.name, 52)}<div class="gmid"><div class="gtop"><b>${E(g.name)}</b><small>${g.last_at ? hhmm(g.last_at) : ''}</small></div><div class="gbot"><span>${g.joined ? E(g.last_body || 'No messages yet') : `${g.members} member${g.members === 1 ? '' : 's'} · ${E(g.about || '')}`}</span>${g.unread > 0 ? `<i class="gun">${g.unread > 99 ? '99+' : g.unread}</i>` : ''}${g.joined ? '' : '<i class="gjoin">Join</i>'}</div></div></a>`;
  const listView = async () => {
    await groupList();
    const q = G.q.toLowerCase(), hit = (g) => !q || (g.name + ' ' + (g.about || '')).toLowerCase().includes(q);
    const mine = G.list.filter((g) => g.joined && hit(g)), more = G.list.filter((g) => !g.joined && hit(g)), rows = G.tab === 'mine' ? mine : more;
    return `<h1>Groups</h1><p class="lede">Chat with authors and readers. Join a group or start your own.</p>
    <div class="panel" style="margin-top:0"><div class="gbar"><div class="tabs2"><button data-gt="mine" class="${G.tab === 'mine' ? 'on' : ''}">My groups (${mine.length})</button><button data-gt="more" class="${G.tab === 'more' ? 'on' : ''}">Discover</button></div><button class="btn btn-solid" id="gnew">+ New group</button></div>
    <input id="gq" class="gsearch" placeholder="Search groups" value="${E(G.q)}"><div class="glist">${rows.length ? rows.map(rowHtml).join('') : `<p class="empty">${G.tab === 'mine' ? '<b>No groups yet.</b><br>Join one from Discover, or create your own.' : 'Nothing new to join. Create a group and invite readers.'}</p>`}</div></div>`;
  };
  const reactBar = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
  const bubble = (m, i, arr) => {
    const prev = arr[i - 1], first = !prev || prev.name !== m.name || prev.mine !== m.mine;
    const rp = m.reply ? `<div class="gq"><b>${E(m.reply.name)}</b><span>${m.reply.deleted ? 'This message was deleted' : E(m.reply.body)}</span></div>` : '';
    const rx = (m.reactions || []).length ? `<div class="grx">${m.reactions.map((r) => `<button data-rx="${m.id}" data-e="${r.emoji}" class="${r.mine ? 'me' : ''}">${r.emoji}${r.n > 1 ? ' ' + r.n : ''}</button>`).join('')}</div>` : '';
    return `<div class="gm ${m.mine ? 'mine' : ''} ${first ? 'first' : ''}" data-m="${m.id}"><span class="gswipe">↩</span><div class="gb">${!m.mine && first ? `<b class="gnm" style="color:${tint(m.name)}">${E(m.name)}</b>` : ''}${m.deleted ? '' : rp}<span class="gt">${m.deleted ? '🚫 <i>This message was deleted</i>' : E(m.body).replace(/\n/g, '<br>')}</span><small>${hhmm(m.at)}</small>${m.deleted ? '' : `<div class="gtools"><button data-rep="${m.id}" title="Reply">↩</button><button data-emo="${m.id}" title="React">😊</button>${m.mine || G.group?.owner_id === G.me ? `<button data-del="${m.id}" title="Delete">🗑</button>` : ''}</div>`}${rx}</div></div>`;
  };
  const paint = (keepBottom) => {
    const box = $('#gmsgs'); if (!box) return;
    const nearEnd = box.scrollHeight - box.scrollTop - box.clientHeight < 90;
    box.innerHTML = G.msgs.length ? G.msgs.map(bubble).join('') : '<p class="empty">Say hello 👋</p>';
    if (keepBottom || nearEnd) box.scrollTop = box.scrollHeight;
    const rb = $('#greply'); if (rb) { rb.hidden = !G.reply; if (G.reply) rb.innerHTML = `<div><b>${G.reply.mine ? 'You' : E(G.reply.name)}</b><span>${E(G.reply.body)}</span></div><button id="gx" type="button">✕</button>`; const x = $('#gx'); if (x) x.onclick = () => { G.reply = null; paint(); }; }
    wire(box);
  };
  const loadMsgs = async (id, first) => {
    try { const r = await A('group-msgs', { id: +id }); G.group = r.group; G.me = r.me; const grew = (r.items.length ? r.items[r.items.length - 1].id : 0) > G.last; G.msgs = r.items; G.last = r.items.length ? r.items[r.items.length - 1].id : 0; paint(first || grew); } catch (e) { if (first) FR.toast(e.message); }
  };
  const doReply = (id) => { G.reply = G.msgs.find((m) => String(m.id) === String(id)) || null; paint(); const i = $('#gin'); if (i) i.focus(); };
  const react = async (id, e) => { try { await A('group-react', { msgId: +id, emoji: e }); } catch (x) { FR.toast(x.message); } loadMsgs(G.cur); };
  const wire = (box) => {
    $$('[data-rep]', box).forEach((b) => (b.onclick = () => doReply(b.dataset.rep)));
    $$('[data-rx]', box).forEach((b) => (b.onclick = () => react(b.dataset.rx, b.dataset.e)));
    $$('[data-del]', box).forEach((b) => (b.onclick = async () => { if (!confirm('Delete this message?')) return; try { await A('group-delete-msg', { msgId: +b.dataset.del }); } catch (x) { FR.toast(x.message); } loadMsgs(G.cur); }));
    $$('[data-emo]', box).forEach((b) => (b.onclick = (ev) => { ev.stopPropagation(); $$('.gpick').forEach((p) => p.remove()); const p = document.createElement('div'); p.className = 'gpick'; p.innerHTML = reactBar.map((e) => `<button>${e}</button>`).join(''); b.parentElement.appendChild(p); $$('button', p).forEach((x) => (x.onclick = () => { p.remove(); react(b.dataset.emo, x.textContent); })); setTimeout(() => document.addEventListener('click', () => p.remove(), { once: true }), 0); }));
    /* swipe a message to the right to reply (touch or mouse) */
    $$('.gm', box).forEach((row) => {
      const gb = $('.gb', row); let x0 = null, dx = 0, fired = false;
      const move = (cx) => { if (x0 === null) return; dx = Math.max(0, Math.min(80, cx - x0)); gb.style.transform = `translateX(${dx}px)`; row.classList.toggle('sw', dx > 18); if (dx > 56 && !fired) { fired = true; doReply(row.dataset.m); } };
      const end = () => { x0 = null; dx = 0; fired = false; gb.style.transform = ''; row.classList.remove('sw'); };
      row.addEventListener('touchstart', (e) => { x0 = e.touches[0].clientX; }, { passive: true });
      row.addEventListener('touchmove', (e) => move(e.touches[0].clientX), { passive: true });
      row.addEventListener('touchend', end); row.addEventListener('touchcancel', end);
      row.addEventListener('pointerdown', (e) => { if (e.pointerType === 'mouse' && !e.target.closest('button')) { x0 = e.clientX; } });
      window.addEventListener('pointermove', (e) => { if (e.pointerType === 'mouse') move(e.clientX); });
      window.addEventListener('pointerup', end);
    });
  };
  const chatView = async (id) => {
    G.cur = id; G.msgs = []; G.last = 0; G.reply = null; G.group = null;
    let name = (G.list.find((g) => String(g.id) === String(id)) || {}).name;
    if (!name) { await groupList(); name = (G.list.find((g) => String(g.id) === String(id)) || {}).name || 'Group'; }
    return `<p class="crumb"><a href="#groups">Groups</a> / ${E(name)}</p><div class="gchat panel" style="margin-top:0"><div class="ghead">${gav(name, 40)}<div><b>${E(name)}</b><small id="gmem"></small></div><button class="btn" id="gleave" style="margin-left:auto">Leave</button></div><div id="gmsgs" class="gmsgs"><p class="empty">Loading…</p></div><div id="greply" class="greply" hidden></div><form id="gform" class="gform"><textarea id="gin" rows="1" maxlength="1500" placeholder="Message"></textarea><button class="gsend" title="Send">➤</button></form></div>`;
  };
  const bindChat = (id) => {
    loadMsgs(id, true).then(() => { const m = $('#gmem'); if (m && G.group) m.textContent = `${G.group.members} member${G.group.members === 1 ? '' : 's'}`; });
    timer = setInterval(() => loadMsgs(id, false), 3500);
    const f = $('#gform'), inp = $('#gin');
    const send = async () => { const body = inp.value.trim(); if (!body) return; inp.value = ''; const rt = G.reply && G.reply.id; G.reply = null; try { await A('group-send', { id: +id, body, ...(rt ? { replyTo: rt } : {}) }); } catch (e) { FR.toast(e.message); inp.value = body; } await loadMsgs(id, true); };
    f.onsubmit = (e) => { e.preventDefault(); send(); };
    inp.onkeydown = (e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); send(); } };
    $('#gleave').onclick = async () => { if (!confirm('Leave this group?')) return; try { await A('group-leave', { id: +id }); } catch (e) { FR.toast(e.message); return; } location.hash = '#groups'; };
  };
  const bindList = () => {
    $$('[data-gt]').forEach((b) => (b.onclick = () => { G.tab = b.dataset.gt; show(); }));
    const q = $('#gq'); if (q) q.oninput = () => { G.q = q.value; const pos = q.selectionStart; show().then?.(() => {}); setTimeout(() => { const n = $('#gq'); if (n) { n.focus(); n.setSelectionRange(pos, pos); } }, 60); };
    $$('.grow').forEach((a) => (a.onclick = async (e) => { if (a.dataset.joined === '1') return; e.preventDefault(); const g = G.list.find((x) => String(x.id) === a.dataset.g); if (!confirm(`Join "${g.name}"?\n\n${g.about || ''}`)) return; try { await A('group-join', { id: +g.id }); location.hash = '#groups/' + g.id; } catch (x) { FR.toast(x.message); } }));
    const n = $('#gnew'); if (n) n.onclick = () => {
      const d = document.createElement('div'); d.className = 'gmodal'; d.innerHTML = `<div class="gm-in"><h2>Create a group</h2><label>Group name<input id="gnn" maxlength="60"></label><label>What is it about?<textarea id="gna" maxlength="300" rows="3"></textarea></label><div class="gm-act"><button class="btn" id="gc">Cancel</button><button class="btn btn-solid" id="gok">Create</button></div></div>`; document.body.appendChild(d);
      $('#gc', d).onclick = () => d.remove(); d.onclick = (e) => { if (e.target === d) d.remove(); };
      $('#gok', d).onclick = async () => { try { const r = await A('group-create', { name: $('#gnn', d).value, about: $('#gna', d).value }); d.remove(); location.hash = '#groups/' + r.id; } catch (e) { FR.toast(e.message); } };
    };
  };

  /* ---------- writing calendar: books first, then one book ---------- */
  const W = { data: null, month: null, sel: null };
  const k2 = (d) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  const d0 = (s) => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d); };
  const calView = async (sub) => {
    W.data = await author('writing', {});
    if (!sub) {
      const b = W.data.books || [];
      return `<h1>Writing calendar</h1><p class="lede">Choose a book to see the days you wrote it.</p><div class="panel" style="margin-top:0">${b.length ? b.map((x) => `<a class="grow" href="#a-cal/${encodeURIComponent(x.key)}"><span class="gav" style="width:46px;height:46px;background:#F3E4EA;color:#8E2F55;font-size:20px">📖</span><div class="gmid"><div class="gtop"><b>${E(x.title)}</b></div><div class="gbot"><span>${fmt(x.total)} words written in total</span></div></div></a>`).join('') : '<p class="empty"><b>No books yet.</b><br>Start a story and your writing days will show up here.</p>'}</div>`;
    }
    const bk = (W.data.books || []).find((x) => x.key === decodeURIComponent(sub));
    if (!bk) return '<p class="empty">Book not found.</p>';
    const today = d0(W.data.today), start = d0(bk.start || W.data.today);
    if (!W.month || W.key !== bk.key) { W.month = new Date(today.getFullYear(), today.getMonth(), 1); W.sel = today; W.key = bk.key; }
    const days = bk.days || {}, y = W.month.getFullYear(), mo = W.month.getMonth(), n = new Date(y, mo + 1, 0).getDate(), lead = new Date(y, mo, 1).getDay();
    let cells = ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((x) => `<div class="h">${x}</div>`).join('') + '<i></i>'.repeat(lead), wrote = 0, missed = 0;
    for (let d = 1; d <= n; d++) {
      const dt = new Date(y, mo, d), key = k2(dt), inRange = dt >= start && dt <= today, did = (days[key] || 0) > 0; let c = '';
      if (inRange && did) { c = 'b'; wrote++; } else if (inRange && dt.getTime() !== today.getTime()) { c = 'r'; missed++; }
      cells += `<i class="${c} ${dt.getTime() === today.getTime() ? 't' : ''} ${dt.getTime() === W.sel.getTime() ? 'sel' : ''}" data-day="${key}" title="${fmt(days[key] || 0)} words">${d}</i>`;
    }
    const sum = (a, b) => { let t = 0; for (let x = new Date(a); x <= b; x.setDate(x.getDate() + 1)) t += days[k2(x)] || 0; return t; };
    const sel = W.sel, ws = new Date(sel); ws.setDate(sel.getDate() - sel.getDay()); const we = new Date(ws); we.setDate(ws.getDate() + 6);
    const dayW = days[k2(sel)] || 0, weekW = sum(ws, we > today ? today : we), monthW = sum(new Date(sel.getFullYear(), sel.getMonth(), 1), new Date(sel.getFullYear(), sel.getMonth() + 1, 0)), yearW = sum(new Date(sel.getFullYear(), 0, 1), new Date(sel.getFullYear(), 11, 31));
    const lbl = sel.getTime() === today.getTime() ? 'Today' : sel.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
    return `<p class="crumb"><a href="#a-cal">Writing calendar</a> / ${E(bk.title)}</p><h1>${E(bk.title)}</h1>
    <div class="panel" style="margin-top:0"><div class="calnav"><button class="btn" data-mv="-1">‹</button><b>${W.month.toLocaleDateString('en-GB', { month: 'long', year: 'numeric' })}</b><button class="btn" data-mv="1">›</button></div><div class="cal">${cells}</div>
    <div class="legend"><span><s style="background:#2F6BFF"></s>Blue: you wrote (${wrote})</span><span><s style="background:#E5484D"></s>Red: no writing (${missed})</span></div>
    <p style="margin:6px 0 10px"><b>Words written · ${E(lbl)}</b></p><div class="cards"><div class="card dark"><div class="k">${sel.getTime() === today.getTime() ? 'Today' : 'That day'}</div><div class="v">${fmt(dayW)}</div></div><div class="card"><div class="k">This week</div><div class="v">${fmt(weekW)}</div></div><div class="card"><div class="k">This month</div><div class="v">${fmt(monthW)}</div></div><div class="card"><div class="k">This year</div><div class="v">${fmt(yearW)}</div></div></div>
    <p style="color:var(--muted);margin-top:10px">Words are counted on the day you add a chapter to this book. Click any day to see its numbers.</p></div>`;
  };
  const bindCal = () => {
    $$('[data-mv]').forEach((b) => (b.onclick = () => { W.month = new Date(W.month.getFullYear(), W.month.getMonth() + +b.dataset.mv, 1); show(); }));
    $$('[data-day]').forEach((i) => (i.onclick = () => { W.sel = d0(i.dataset.day); show(); }));
  };

  /* ---------- favorites ---------- */
  const favView = async () => {
    const r = await author('favs', {});
    return `<h1>Favorites</h1><p class="lede">How many readers saved each of your books. This updates live.</p><div class="cards"><div class="card dark"><div class="k">Total saves</div><div class="v" id="ftotal">${fmt(r.total)}</div></div></div><div class="panel"><div id="flist">${favRows(r.items)}</div></div>`;
  };
  const favRows = (items) => (items || []).length ? items.map((b) => `<div class="rev" style="display:flex;justify-content:space-between;gap:12px"><b>${E(b.title)}</b><span>❤ <b>${fmt(b.saves)}</b></span></div>`).join('') : '<p class="empty">No published books yet.</p>';
  const bindFav = () => { timer = setInterval(async () => { try { const r = await author('favs', {}); const t = $('#ftotal'), l = $('#flist'); if (!t || !l) return stop(); t.textContent = fmt(r.total); l.innerHTML = favRows(r.items); } catch {} }, 10000); };

  /* ---------- hook into the dashboard ---------- */
  X.V.groups = async (sub) => (sub ? chatView(sub) : listView());
  X.V['a-cal'] = calView;
  X.V['a-favs'] = favView;
  const prev = X.bind;
  X.bind = (route, sub) => {
    stop();
    prev(route, sub);
    if (route === 'groups') (sub ? bindChat(sub) : bindList());
    if (route === 'a-cal') bindCal();
    if (route === 'a-favs') bindFav();
  };
  const rd = X.nav.reader, at = rd.findIndex((x) => x[0] === 'rewards');
  rd.splice(at + 1, 0, ['groups', 'Groups']);
  const au = X.nav.author, st = au.findIndex((x) => x[0] === 'a-stats');
  au.splice(st + 1, 0, ['a-favs', 'Favorites']);
};
