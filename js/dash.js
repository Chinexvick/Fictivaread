/* Reader and author dashboard. Same account and data as the app. */
(async () => {
  if (!FR.signedIn()) { location.replace('/login/?next=/me/'); return; }
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const E = FR.esc, A = (a, b) => FR.api(a, b), AU = (a, b) => FR.api.call(null, a, b);
  const author = (a, b) => fetch('/api/author/' + a, { method: 'POST', headers: { 'content-type': 'application/json', authorization: 'Bearer ' + FR.tok.get() }, body: JSON.stringify(b || {}) }).then(async (r) => { const t = await r.text(); if (t.trimStart().startsWith('<')) throw new Error('The service is busy. Try again.'); const d = JSON.parse(t || '{}'); if (!r.ok) throw new Error(d.error || 'Something went wrong.'); return d; });
  const view = $('#view'), side = $('#side');
  let D, CFG = {}, AS = null, route = (location.hash || '#home').slice(1);

  const load = async () => { [D, CFG] = await Promise.all([A('bootstrap'), A('config').catch(() => ({}))]); };
  try { await load(); } catch (e) { view.innerHTML = `<p class="empty">${E(e.message)}</p>`; return; }
  try { localStorage.setItem('fr_vip', D.me.vip ? '1' : '0'); } catch {}
  const me = () => D.me, books = () => D.books, byId = (id) => books().find((b) => b.id === id);
  const isAuthor = () => me().role === 'author' || books().some((b) => b.author_id === me().id);
  const ago = FR.ago;

  const NAV = () => [
    ['home', 'Overview'], ['library', 'My library'], ['wallet', 'ZUBA wallet'], ['vip', 'VIP & memberships'], ['gems', 'Gems'], ['rewards', 'Rewards & tasks'],
    ['inbox', `Notifications${D.notifs.filter((n) => !n.read).length ? ` <span class="dot">${D.notifs.filter((n) => !n.read).length}</span>` : ''}`], ['profile', 'Profile & settings'],
    ...(isAuthor() ? [['grp', 'Author centre'], ['a-home', 'Earnings'], ['a-books', 'My books'], ['a-cal', 'Writing calendar'], ['a-reviews', 'Reader reviews'], ['a-msgs', 'Messages'], ['a-contracts', 'Contracts']] : []),
    ['support', 'Help & guidelines'],
  ];
  const renderSide = () => {
    const m = me();
    side.innerHTML = `<div class="me"><div class="avatar">${m.avatar && /^a[0-9a-f]{18}$/.test(m.avatar) ? `<img src="${FR.assetUrl(m.avatar)}" alt="">` : E((m.name || '?')[0].toUpperCase())}</div><div><b>${E(m.name)}</b><span class="badge ${isAuthor() ? 'au' : ''}">${isAuthor() ? 'Author' : 'Reader'}</span></div></div><nav aria-label="Account">${NAV().map(([k, l]) => (k === 'grp' ? `<span class="grp">${l}</span>` : `<a href="#${k}" class="${route === k ? 'on' : ''}">${l}</a>`)).join('')}<a href="#" id="lo">Log out</a></nav>`;
    $('#lo').onclick = (e) => { e.preventDefault(); FR.logout(); };
  };
  const card = (k, v, dark) => `<div class="card ${dark ? 'dark' : ''}"><div class="k">${k}</div><div class="v">${v}</div></div>`;
  const cov = (b) => `<div class="cov">${FR.cover(b)}</div>`;
  const shelf = (list) => (list.length ? `<div class="shelf">${list.map((b) => `<a href="/book/?id=${encodeURIComponent(b.id)}">${cov(b)}<h3>${E(b.title)}</h3></a>`).join('')}</div>` : '<p class="empty">Nothing here yet.</p>');
  const tbl = (head, rows) => `<div class="tbl-wrap"><table class="tbl"><thead><tr>${head.map((h) => `<th>${h}</th>`).join('')}</tr></thead><tbody>${rows.join('') || `<tr><td colspan="${head.length}" class="empty">Nothing yet.</td></tr>`}</tbody></table></div>`;
  const stat = (s) => `<span class="tag2 ${{ paid: 'ok', approved: 'info', processing: 'warn', requested: 'warn', rejected: 'bad' }[s] || ''}">${{ requested: 'Confirmed', processing: 'Processing', approved: 'Approved', paid: 'Paid', rejected: 'Declined' }[s] || E(s)}</span>`;

  async function pay(body) {
    try {
      const r = await A('pay-start', body);
      sessionStorage.setItem('fr_pay_ref', r.ref);
      const u = FR.safeUrl(r.url);
      if (!u) throw new Error('Could not open the payment page.');
      location.href = u;
    } catch (e) { FR.toast(e.message); }
  }

  const V = {
    home() {
      const m = me(), cont = D.progress.map((p) => ({ p, b: byId(p.book_id) })).filter((x) => x.b).sort((a, b) => new Date(b.p.updated_at) - new Date(a.p.updated_at)).slice(0, 6);
      return `<h1>Hello, ${E(m.name)}</h1><p class="lede">Your account is the same on the website and in the app.</p><div class="cards">${card('ZUBA balance', m.coins, true)}${card('Bonus ZUBA', m.bonus || 0)}${card('Gems', m.gems || 0)}${card('Reading streak', (m.streak || 0) + ' days')}</div><h2 style="margin:6px 0 12px">Continue reading</h2>${cont.length ? `<div class="shelf">${cont.map(({ p, b }) => `<a href="/read/?id=${encodeURIComponent(b.id)}&ch=${p.chapter}">${cov(b)}<h3>${E(b.title)}</h3><span class="badge">Chapter ${p.chapter}</span></a>`).join('')}</div>` : '<p class="empty">Start a story and it will appear here.</p>'}`;
    },
    library() { const ids = new Set(D.library.map((x) => x.book_id || x)); return `<h1>My library</h1><p class="lede">Stories you saved.</p>${shelf(books().filter((b) => ids.has(b.id)))}`; },
    wallet() {
      const packs = CFG.packs || [], m = me();
      return `<h1>ZUBA wallet</h1><p class="lede">ZUBA unlocks chapters and sends gifts. Bonus ZUBA is spent first.</p><div class="cards">${card('ZUBA', m.coins, true)}${card('Bonus ZUBA', m.bonus || 0)}</div><h2 style="margin:6px 0 12px">Buy ZUBA</h2><div class="packs">${packs.map((p, i) => `<button class="pack ${i === 0 ? 'hot' : ''}" data-pack="${i}"><div class="n">${p.coins}</div>${p.bonus ? `<div class="b">+${p.bonus} bonus${i === 0 ? ' · welcome offer' : ''}</div>` : '<div class="b">&nbsp;</div>'}<div class="p">${FR.naira(p.ngn)}</div></button>`).join('') || '<p class="empty">Prices are loading.</p>'}</div><p style="color:var(--muted);font-size:13px;margin:12px 0 22px">You pay on a secure payment page. ZUBA is added once the payment is confirmed. The first pack is a one-time welcome offer.</p><h2 style="margin-bottom:10px">History</h2>${tbl(['When', 'What', 'Amount'], D.tx.map((t) => `<tr><td>${ago(t.created_at)}</td><td>${E(t.note || t.kind)}</td><td>${['sub', 'earn_ngn'].includes(t.kind) ? FR.usd(t.amount) : t.amount}</td></tr>`))}`;
    },
    vip() {
      const m = me(), sp = CFG.shortPlans || {}, until = m.short_until && new Date(m.short_until) > new Date() ? new Date(m.short_until) : null;
      const row = (id, name, sub, p) => (p ? `<button class="pack" data-short="${id}"><div class="n">${name}</div><div class="b">${E(sub)}</div><div class="p">${FR.naira(p)}</div></button>` : '');
      return `<h1>VIP & memberships</h1><p class="lede">Read more for less.</p><div class="panel" style="margin-top:0"><h2>VIP</h2><p>${m.vip ? 'Active until ' + new Date(m.vip_until).toLocaleDateString() : 'Daily bonus ZUBA, no ads and VIP perks.'}</p><div class="pad"></div><button class="btn btn-solid" id="buyvip">${m.vip ? 'Extend 30 days' : 'Join VIP'} · ${FR.naira(CFG.vipNgn || 0)}</button></div><div class="panel"><h2>Short Story Membership</h2><p>${until ? 'Active until ' + until.toLocaleDateString() : 'Unlimited short stories, no ZUBA needed, no ad breaks.'}</p><div class="pad"></div><div class="packs">${row('weekly', 'Weekly', sp.weekly && sp.weekly.renew_ngn ? 'Intro price, then ' + FR.naira(sp.weekly.renew_ngn) : 'Per week', sp.weekly && sp.weekly.ngn)}${row('monthly', 'Monthly', '30 days', sp.monthly && sp.monthly.ngn)}${row('yearly', 'Yearly', 'Best value', sp.yearly && sp.yearly.ngn)}</div></div>`;
    },
    gems() { const m = me(), cost = CFG.gemCost || 10; return `<h1>Gems</h1><p class="lede">Use gems to vote for stories. Earn them by reading daily or top-ups, or buy them with ZUBA.</p><div class="cards">${card('Your gems', m.gems || 0, true)}${card('Cost per gem', cost + ' ZUBA')}</div><div class="row2">${[1, 5, 10].map((n) => `<button class="btn btn-ghost2" data-gems="${n}">Buy ${n} gem${n > 1 ? 's' : ''} · ${n * cost} ZUBA</button>`).join('')}</div>`; },
    rewards() {
      const tasks = CFG.tasks || [];
      return `<h1>Rewards & tasks</h1><p class="lede">Check in daily and complete tasks for bonus ZUBA.</p><div class="panel" style="margin-top:0"><h2>Daily check-in</h2><p>${me().checked_in ? 'You checked in today. Come back tomorrow.' : 'Check in today for free ZUBA.'}</p><div class="pad"></div><button class="btn btn-solid" id="ck" ${me().checked_in ? 'disabled' : ''}>Check in</button></div><div class="panel"><h2>Special tasks</h2>${tasks.length ? tasks.map((t) => `<div class="rev"><b>${E(t.title)}</b> <span class="badge">${t.coins ? '+' + t.coins + ' ZUBA ' : ''}${t.gems ? '+' + t.gems + ' gem' : ''}</span><p>${E(t.descr || '')}</p><div class="row2" style="margin-top:8px">${t.claimed ? '<span class="tag2 ok">Claimed</span>' : `<button class="btn btn-solid" data-tstart="${t.id}" data-link="${E(FR.safeUrl(t.link || ''))}">Start</button><button class="btn btn-ghost2" data-tclaim="${t.id}">Claim</button>`}</div></div>`).join('') : '<p class="empty">No tasks right now.</p>'}</div>`;
    },
    inbox() {
      return `<h1>Notifications</h1><p class="lede">Tap one to open it.</p><div class="panel" style="margin-top:0">${D.notifs.length ? D.notifs.map((n) => `<div class="rev"><a href="#" data-n="${n.id}" style="display:block"><b>${E(n.text)}</b><br><small style="color:var(--muted)">${ago(n.created_at)}${n.read ? '' : ' · new'}</small></a></div>`).join('') : '<p class="empty">You are all caught up.</p>'}</div>`;
    },
    profile() {
      const m = me();
      return `<h1>Profile & settings</h1><p class="lede">Your pen name and full name are locked once set. To change them, email <a href="mailto:support@fictivaread.com" style="color:var(--rose);font-weight:600">support@fictivaread.com</a>.</p><div class="panel" style="margin-top:0"><label class="fld"><span>Pen name</span><input value="${E(m.name)}" disabled></label><label class="fld"><span>Full name</span><input value="${E(m.full_name || '')}" disabled></label><label class="fld"><span>Email</span><input value="${E(m.email)}" disabled></label><label class="fld"><span>Bio</span><textarea id="bio" rows="3" maxlength="300">${E(m.bio || '')}</textarea></label><button class="btn btn-solid" id="sbio">Save bio</button></div><div class="panel"><h2>Content settings</h2><label class="row2"><input type="checkbox" id="adult" ${m.adult_ok ? 'checked' : ''}> Show 18+ stories (I confirm I am 18 or older)</label></div><div class="panel"><h2>Account</h2><p style="color:var(--muted);margin-bottom:12px">Switching off your account stops you signing in. Your records are kept safely. Contact support to return.</p><button class="btn btn-ghost2" id="off">Switch off my account</button></div>`;
    },
    support() { return `<h1>Help & guidelines</h1><p class="lede">Email <a href="mailto:${E(CFG.supportEmail || 'support@fictivaread.com')}" style="color:var(--rose);font-weight:600">${E(CFG.supportEmail || 'support@fictivaread.com')}</a> for anything you need.</p><div class="panel" style="margin-top:0"><h2>Content guidelines</h2><p style="white-space:pre-line">${E(CFG.guidelines || 'Our content guidelines will be published here soon.')}</p></div>`; },
    async 'a-home'() {
      AS = AS || await author('state'); const e = AS.earnings || {};
      return `<h1>Earnings</h1><p class="lede">You earn 50% of every ZUBA spent on your stories. Sales show here as they happen.</p><div class="cards">${card('Available', FR.usd(e.available || 0), true)}${card('Pending', FR.usd(e.pending || 0))}${card('Paid out', FR.usd(e.paid || 0))}${card('Total earned', FR.usd(e.total || 0))}</div><div class="panel"><h2>Withdrawals</h2><p style="color:var(--muted);margin-bottom:12px">Use the account details of the country you live in. Payments are made manually between the 1st and 30th day after you place a withdrawal. Stages: Confirmed, Processing, Approved, Paid. Add or change payout details and request a withdrawal in the app.</p>${tbl(['Requested', 'Amount', 'Status'], (AS.payouts || []).map((p) => `<tr><td>${ago(p.created_at)}</td><td>${FR.usd(p.amount)}</td><td>${stat(p.status)}</td></tr>`))}</div><div class="panel"><h2>By story</h2>${tbl(['Story', 'Reads', 'Earned'], (AS.perBook || []).map((b) => `<tr><td>${E(b.title)}</td><td>${FR.compact(b.reads || 0)}</td><td>${FR.usd(b.cents || 0)}</td></tr>`))}</div>`;
    },
    async 'a-books'() { const mine = books().filter((b) => b.author_id === me().id); return `<h1>My books</h1><p class="lede">Upload and edit chapters in the app or from the Author centre. Stories marked Completed are locked.</p>${tbl(['Story', 'Rating', 'Chapters', 'Status'], mine.map((b) => `<tr><td><a href="/book/?id=${encodeURIComponent(b.id)}"><b>${E(b.title)}</b></a></td><td>${E(b.age_rating || '16+')}</td><td>${b.chapters}</td><td>${E(b.status)}</td></tr>`))}`; },
    async 'a-cal'() {
      const r = await A('author-calendar'), days = new Set((r.days || []).map((x) => x.d)), today = new Date(r.today + 'T00:00:00'), from = r.from ? new Date(r.from + 'T00:00:00') : null;
      const y = today.getFullYear(), mo = today.getMonth(), n = new Date(y, mo + 1, 0).getDate(), lead = new Date(y, mo, 1).getDay();
      let cells = ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((x) => `<div class="h">${x}</div>`).join('') + '<i></i>'.repeat(lead), bl = 0, rd = 0;
      for (let d = 1; d <= n; d++) { const dt = new Date(y, mo, d), key = `${y}-${String(mo + 1).padStart(2, '0')}-${String(d).padStart(2, '0')}`, past = dt <= today, counted = from && dt >= from && past; const did = days.has(key); let c = ''; if (counted && did) { c = 'b'; bl++; } else if (counted && dt < today) { c = 'r'; rd++; } cells += `<i class="${c} ${dt.getTime() === today.getTime() ? 't' : ''}">${d}</i>`; }
      return `<h1>Writing calendar</h1><p class="lede">${today.toLocaleDateString('en-GB', { month: 'long', year: 'numeric' })}</p><div class="panel" style="margin-top:0"><div class="cal">${cells}</div><div class="legend"><span><s style="background:#2F6BFF"></s>Blue: you wrote or updated a chapter</span><span><s style="background:#E5484D"></s>Red: a day with no writing or updates</span></div><p><b>${bl}</b> days written · <b>${rd}</b> missed this month</p><p style="color:var(--muted);margin-top:10px">Readers come back to authors who show up. A little every day keeps your story fresh and builds a loyal audience.</p></div>`;
    },
    async 'a-reviews'() { AS = AS || await author('state'); const rv = AS.reviews || []; return `<h1>Reader reviews</h1><p class="lede">Reply to your readers. They are notified by email and in the app.</p><div class="panel" style="margin-top:0">${rv.length ? rv.map((x, i) => `<div class="rev"><b>${E(x.title)}</b> · ${E(x.author)} <span class="stars">${'★'.repeat(Math.round(x.rating))}</span><p>${E(x.body || '')}</p>${x.reply ? `<div class="reply"><b>Your reply:</b> ${E(x.reply)}</div>` : `<div class="cm-form"><input maxlength="600" placeholder="Write a reply" data-rin="${i}"><button class="btn btn-solid" data-reply="${i}">Reply</button></div>`}</div>`).join('') : '<p class="empty">No reviews yet.</p>'}</div>`; },
    async 'a-msgs'() { const r = await A('inbox'); return `<h1>Messages</h1><p class="lede">Chat with our editorial team.</p><div class="panel" style="margin-top:0"><div class="msgs">${(r.messages || []).map((m) => `<div class="msg ${m.from_staff ? '' : 'me'}"><small>${m.from_staff ? E(m.staff || 'Fictiva team') : 'You'}</small>${E(m.body)}</div>`).join('') || '<p class="empty">No messages yet.</p>'}</div><form class="cm-form" id="mf"><input id="mb" maxlength="1500" placeholder="Write a reply" autocomplete="off"><button class="btn btn-solid">Send</button></form></div>`; },
    async 'a-contracts'() { AS = AS || await author('state'); return `<h1>Contracts</h1><p class="lede">Offers from our editors. Review and sign them in the app.</p>${tbl(['Number', 'Story', 'Type', 'Status'], (AS.contracts || []).map((c) => `<tr><td>${E(c.number || '')}</td><td>${E(c.title)}</td><td>${E(c.kind)}</td><td><span class="tag2 info">${E(c.status)}</span></td></tr>`))}`; },
  };

  async function show() {
    route = (location.hash || '#home').slice(1);
    if (!V[route]) route = 'home';
    renderSide();
    view.innerHTML = '<p class="empty">Loading…</p>';
    try { view.innerHTML = await V[route](); } catch (e) { view.innerHTML = `<p class="empty">${E(e.message)}</p>`; return; }
    bind();
  }
  const refresh = async () => { await load(); AS = null; await show(); };

  function bind() {
    $$('[data-pack]').forEach((b) => (b.onclick = () => pay({ kind: 'coins', pack: +b.dataset.pack })));
    $$('[data-short]').forEach((b) => (b.onclick = () => pay({ kind: 'short', plan: b.dataset.short })));
    const bv = $('#buyvip'); if (bv) bv.onclick = () => pay({ kind: 'vip' });
    $$('[data-gems]').forEach((b) => (b.onclick = async () => { try { await A('buy-gems', { gems: +b.dataset.gems }); FR.toast('Gems added'); refresh(); } catch (e) { FR.toast(e.message); } }));
    const ck = $('#ck'); if (ck) ck.onclick = async () => { try { await A('checkin'); FR.toast('Checked in'); refresh(); } catch (e) { FR.toast(e.message); } };
    $$('[data-tstart]').forEach((b) => (b.onclick = async () => { try { await A('task-start', { taskId: +b.dataset.tstart }); if (b.dataset.link) window.open(b.dataset.link, '_blank', 'noopener,noreferrer'); FR.toast('Finish the task, wait a moment, then tap Claim.'); } catch (e) { FR.toast(e.message); } }));
    $$('[data-tclaim]').forEach((b) => (b.onclick = async () => { try { await A('task-claim', { taskId: +b.dataset.tclaim }); FR.toast('Reward added'); refresh(); } catch (e) { FR.toast(e.message); } }));
    $$('[data-n]').forEach((a) => (a.onclick = (e) => { e.preventDefault(); const n = D.notifs.find((x) => String(x.id) === a.dataset.n); if (!n) return; A('read-notifs', {}).catch(() => {}); const p = String(n.ref || '').split(':'); if (p[0] === 'book') location.href = '/book/?id=' + encodeURIComponent(p[1]); else if (p[0] === 'chapter') location.href = `/read/?id=${encodeURIComponent(p[1])}&ch=${encodeURIComponent(p[2])}`; else if (n.kind === 'message' || n.ref === 'inbox') location.hash = '#a-msgs'; else FR.toast(n.text); }));
    const sb = $('#sbio'); if (sb) sb.onclick = async () => { try { await A('profile', { bio: $('#bio').value }); FR.toast('Saved'); refresh(); } catch (e) { FR.toast(e.message); } };
    const ad = $('#adult'); if (ad) ad.onchange = async () => { try { await A('set-adult', { adult: ad.checked }); FR.toast('Updated'); } catch (e) { FR.toast(e.message); ad.checked = !ad.checked; } };
    const off = $('#off'); if (off) off.onclick = async () => { if (!confirm('Switch off your account? You will not be able to sign in. Contact support to return.')) return; try { await A('delete-account'); FR.tok.clear(); location.href = '/'; } catch (e) { FR.toast(e.message); } };
    $$('[data-reply]').forEach((b) => (b.onclick = async () => { const x = (AS.reviews || [])[+b.dataset.reply], t = $(`[data-rin="${b.dataset.reply}"]`).value.trim(); if (!t) return; try { await A('review-reply', { bookId: x.book_id, rid: x.rid, body: t }); FR.toast('Reply sent'); AS = null; show(); } catch (e) { FR.toast(e.message); } }));
    const mf = $('#mf'); if (mf) mf.onsubmit = async (e) => { e.preventDefault(); const t = $('#mb').value.trim(); if (!t) return; try { await A('inbox-send', { body: t }); show(); } catch (er) { FR.toast(er.message); } };
  }

  addEventListener('hashchange', show);
  // Come back from the payment page: confirm the payment, then refresh balances.
  const ref = sessionStorage.getItem('fr_pay_ref');
  if (ref) {
    sessionStorage.removeItem('fr_pay_ref');
    try { for (let i = 0; i < 6; i++) { const s = await A('pay-status', { ref }); if (s.status === 'paid') { FR.toast('Payment confirmed. Thank you!'); await load(); break; } if (s.status === 'failed') { FR.toast('That payment did not go through.'); break; } await new Promise((r) => setTimeout(r, 2000)); } } catch {}
  }
  show();
})();
