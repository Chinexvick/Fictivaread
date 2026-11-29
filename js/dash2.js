/* More of the account area: library, community, rewards, gems, VIP, statistics, badges, settings and author tools.
   Every view here reads and writes the same data as the app. */
window.FRDash2 = (ctx) => {
  const { FR, E, A, author, me, books, byId, D, show, refresh, cov, card, tbl } = ctx;
  const CFG = new Proxy({}, { get: (_, k) => (ctx.CFG || {})[k] });
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)], enc = encodeURIComponent;
  const ago = FR.ago, av = (a) => (a && /^a[0-9a-f]{18}$/.test(a) ? `<img src="${FR.assetUrl(a)}" alt="">` : '');
  const daily = (k) => ((D().daily || []).find((x) => x.key === k) || {}).n || 0;
  const act = async (action, body, msg, after) => { try { const r = await A(action, body); if (msg) FR.toast(msg); if (after !== false) await refresh(); return r || {}; } catch (e) { FR.toast(e.message); return null; } };
  let CAT = null;
  const catalog = async (force) => { if (!CAT || force) { try { CAT = await A('catalog'); } catch { CAT = CAT || { books: [], posts: [], comments: [], votes: [], people: [], followers: [] }; } } return CAT; };
  const L = { tab: 'reading', f: 'all', edit: false, sel: new Set(), mode: 'grid' }, C = { filter: 'all', open: new Set(), compose: false };
  const isShort = (b) => !!b.is_short;

  /* ---------- library ---------- */
  const libBooks = () => {
    const inLib = new Set((D().library || []).map((x) => x.book_id || x)), prog = D().progress || [];
    let list = L.tab === 'reading' ? books().filter((b) => inLib.has(b.id)) : prog.slice().sort((a, b) => new Date(b.updated_at) - new Date(a.updated_at)).map((p) => byId(p.book_id)).filter(Boolean);
    return list.filter((b) => (L.f === 'all' || (L.f === 'short' ? isShort(b) : !isShort(b))));
  };
  const V = {
    library() {
      const list = libBooks(), prog = Object.fromEntries((D().progress || []).map((p) => [p.book_id, p.chapter]));
      const seg = (k, arr, cur) => `<div class="seg">${arr.map(([v, l]) => `<button data-${k}="${v}" class="${cur === v ? 'on' : ''}">${l}</button>`).join('')}</div>`;
      const rec = books().filter((b) => !(D().library || []).some((x) => (x.book_id || x) === b.id)).sort((a, b) => (b.reads || 0) - (a.reads || 0)).slice(0, 8);
      const tile = (b) => `<a href="${L.edit ? '#library' : '/book/?id=' + enc(b.id)}" ${L.edit ? `data-pick="${E(b.id)}"` : ''}>${L.edit ? `<input type="checkbox" ${L.sel.has(b.id) ? 'checked' : ''} tabindex="-1" aria-label="Select ${E(b.title)}">` : ''}${cov(b)}<h3>${E(b.title)}</h3>${prog[b.id] ? `<span class="badge">Chapter ${prog[b.id]} of ${b.chapters}</span>` : '<span class="badge">Not started</span>'}</a>`;
      return `<h1>My library</h1><p class="lede">Stories you saved, and the ones you opened.</p><div class="lib-top">${seg('lt', [['reading', 'Reading'], ['viewed', 'Viewed']], L.tab)}${seg('lf', [['all', 'All'], ['novel', 'Novels'], ['short', 'Shorts']], L.f)}<div class="seg">${L.tab === 'reading' && list.length ? `<button id="ledit">${L.edit ? 'Done' : 'Edit books'}</button>` : ''}<a class="btn btn-ghost2 sm" href="#waitfree">Wait for free</a></div></div>
      ${L.edit && L.sel.size ? `<div class="cta" style="margin-bottom:12px"><button class="btn btn-solid" id="lrm">Remove ${L.sel.size} selected</button></div>` : ''}
      ${list.length ? `<div class="shelf ${L.edit ? 'edit' : ''}">${list.map(tile).join('')}</div>` : `<div class="panel" style="margin-top:0"><p class="empty"><b>${L.tab === 'reading' ? 'Your shelf is empty' : 'Nothing viewed yet'}</b><br>${L.tab === 'reading' ? 'Add a story to your library and it will wait here for you.' : 'Stories you open will be listed here.'}</p></div>${rec.length ? `<h2 style="margin:18px 0 10px">Recommended for you</h2><div class="shelf">${rec.map((b) => `<a href="/book/?id=${enc(b.id)}">${cov(b)}<h3>${E(b.title)}</h3></a>`).join('')}</div>` : ''}`}`;
    },
    waitfree() {
      const inLib = new Set((D().library || []).map((x) => x.book_id || x)), waits = Object.fromEntries((D().waits || []).map((w) => [w.book_id, new Date(w.at)]));
      const list = books().filter((b) => b.mono === 'coins' && inLib.has(b.id));
      const row = (b) => { const at = waits[b.id], next = at ? new Date(at.getTime() + 23 * 3600e3) : null, ready = !next || next <= new Date(), left = next ? Math.max(0, next - new Date()) : 0;
        return `<div class="rev" style="display:flex;gap:12px;align-items:center"><div style="width:48px">${cov(b)}</div><div style="flex:1"><b>${E(b.title)}</b><br><small class="muted">${ready ? 'A free chapter is ready' : `Ready in ${Math.floor(left / 3600e3)}h ${Math.floor((left % 3600e3) / 60e3)}m`}</small></div><button class="btn ${ready ? 'btn-solid' : 'btn-ghost2'}" data-wf="${E(b.id)}" ${ready ? '' : 'disabled'}>Unlock free</button></div>`; };
      return `<h1>Wait for free</h1><p class="lede">Every 23 hours you can open one locked chapter in each ZUBA story, free. Add a ZUBA story to your library to see it here.</p><div class="panel" style="margin-top:0">${list.length ? list.map(row).join('') : '<p class="empty"><b>No stories waiting.</b><br>Add a ZUBA story to your library and its free chapters will show up here.</p>'}</div>`;
    },
    wallet() {
      const packs = CFG.packs || [], m = me(), label = { topup: 'ZUBA top-up', unlock: 'Chapter unlocked', bonus: 'Bonus ZUBA', gift: 'Gift to author', sub: 'Subscription', earn: 'Chapter sale', earn_ngn: 'Tier earning', spend: 'Spent' };
      return `<h1>ZUBA wallet</h1><p class="lede">ZUBA unlocks chapters and sends gifts. Bonus ZUBA is spent first. Unlocked chapters stay yours.</p><div class="cards">${card('ZUBA', m.coins, true)}${card('Bonus ZUBA', m.bonus || 0)}${card('Gems', m.gems || 0)}</div><h2 style="margin:6px 0 12px">Top up</h2><div class="packs">${packs.map((p, i) => `<button class="pack ${i === 0 ? 'hot' : ''}" data-pack="${i}"><div class="n">${p.coins} <small>Coins</small></div>${p.bonus ? `<div class="b">+${p.bonus} bonus${i === 0 ? ' · one-time welcome offer' : ''}</div>` : '<div class="b">&nbsp;</div>'}<div class="p">${FR.naira(p.ngn)}</div></button>`).join('') || '<p class="empty">Prices are loading.</p>'}</div><p style="color:var(--muted);font-size:13px;margin:12px 0 22px">Pay securely online. ZUBA is added to your balance as soon as your payment is confirmed. The first pack is a one-time welcome offer.</p><h2 style="margin-bottom:10px">History</h2>${(D().tx || []).length ? tbl(['When', 'What', 'Amount'], D().tx.map((t) => `<tr><td>${ago(t.created_at)}</td><td><b>${E(label[t.kind] || 'Wallet')}</b><br><small class="muted">${E(t.note || '')}</small></td><td>${['sub', 'earn_ngn'].includes(t.kind) ? FR.usd(t.amount) : (t.amount > 0 ? '+' : '') + t.amount}</td></tr>`)) : '<p class="empty">Top-ups, unlocked chapters and subscriptions will be listed here.</p>'}`;
    },
    vip() {
      const m = me(), sp = CFG.shortPlans || {}, until = m.short_until && new Date(m.short_until) > new Date() ? new Date(m.short_until) : null, claimed = daily('claim:vip') > 0;
      const row = (id, name, sub, p) => (p ? `<button class="pack" data-short="${id}"><div class="n">${name}</div><div class="b">${E(sub)}</div><div class="p">${FR.naira(p)}</div></button>` : '');
      return `<h1>VIP & memberships</h1><p class="lede">Read more for less.</p><div class="panel" style="margin-top:0"><h2>Fictiva VIP</h2><p style="margin-bottom:8px">${m.vip ? 'Active until ' + new Date(m.vip_until).toLocaleDateString() : 'More reading for less. Pay once for 30 days.'}</p><ul class="ticks2"><li>30 bonus ZUBA every day (900 a month)</li><li>No ads, ever</li><li>VIP badge on your profile</li><li>Extra gifts in weekly challenges</li><li>Priority customer support</li></ul><div class="pad"></div><div class="cta">${m.vip ? `<button class="btn btn-solid" id="vipd" ${claimed ? 'disabled' : ''}>${claimed ? "Today's 30 bonus ZUBA claimed" : "Claim today's 30 bonus ZUBA"}</button>` : ''}<button class="btn ${m.vip ? 'btn-ghost2' : 'btn-solid'}" id="buyvip">${m.vip ? 'Extend 30 days' : 'Join VIP'} · ${FR.naira(CFG.vipNgn || 0)}</button></div><p class="muted" style="margin-top:10px">Pay securely with card, bank transfer or USSD. VIP switches on as soon as your payment is confirmed.</p></div><div class="panel"><h2>Short Story Membership</h2><p>${until ? 'Active until ' + until.toLocaleDateString() : 'Unlimited access to every short story, no ZUBA needed, no ad breaks, and new short stories added all the time.'}</p><div class="pad"></div><div class="packs">${row('weekly', 'Weekly', sp.weekly && sp.weekly.renew_ngn ? 'First week at the intro price, then ' + FR.naira(sp.weekly.renew_ngn) + ' a week' : 'Per week', sp.weekly && sp.weekly.ngn)}${row('monthly', 'Monthly', '30 days of short stories', sp.monthly && sp.monthly.ngn)}${row('yearly', 'Yearly', 'Best value for avid readers', sp.yearly && sp.yearly.ngn)}</div><p class="muted" style="margin-top:10px">Payments are one-off for the period you choose. Renew any time from this page.</p></div>`;
    },
    gems() {
      const m = me(), cost = CFG.gemCost || 10;
      return `<h1>Gems</h1><p class="lede">1 gem = 10 bonus ZUBA, or a vote for your favourite story.</p><div class="cards">${card('Gems left', m.gems || 0, true)}${card('Cost per gem', cost + ' ZUBA')}</div>
      <div class="panel"><h2>How to get gems</h2><ul class="ticks2"><li>Read 10 chapters in a day: +1 gem (see Rewards &amp; tasks)</li><li>Top up your ZUBA: +3 gems</li><li>Complete special tasks</li><li>Or buy gems with ZUBA below</li></ul></div>
      <div class="panel"><h2>Buy gems with ZUBA</h2><div class="row2">${[1, 5, 10].map((n) => `<button class="btn btn-ghost2" data-gems="${n}">Buy ${n} gem${n > 1 ? 's' : ''} · ${n * cost} ZUBA</button>`).join('')}</div></div>
      <div class="panel"><h2>Exchange gems for bonus ZUBA</h2><div class="row2">${[1, 5, 10].map((n) => `<button class="btn btn-ghost2" data-xg="${n}" ${(m.gems || 0) < n ? 'disabled' : ''}>${n} gem${n > 1 ? 's' : ''} → ${n * 10} bonus ZUBA</button>`).join('')}</div></div>
      <div class="panel"><h2>Vote for a story</h2><p class="muted">Open any story and tap <b>Vote with gems</b> to lift it up the rankings.</p><div class="pad"></div><a class="btn btn-ghost2" href="/explore/?tab=rank">See the rankings</a></div>`;
    },
    rewards() {
      const m = me(), T = [['read3', 'Read 3 chapters', 'read', 3, 5, 0], ['read10', 'Read 10 chapters', 'read', 10, 0, 1], ['save', 'Add a story to your library', 'save', 1, 2, 0], ['follow', 'Follow an author', 'follow', 1, 2, 0], ['talk', 'Comment in the Community', 'talk', 1, 3, 0]];
      const next = (m.streak_alive && m.checked_in ? m.streak : m.streak_alive ? m.streak : 0) + 1, reward = Math.min(2 + next, 10) + (next % 7 === 0 ? 20 : 0), tasks = CFG.tasks || [];
      return `<h1>Rewards & tasks</h1><p class="lede">Check in daily and complete tasks for bonus ZUBA. Bonus ZUBA is spent before your paid ZUBA.</p><div class="cards">${card('Bonus ZUBA', m.bonus || 0, true)}${card('Gems', m.gems || 0)}${card('Day streak', (m.streak_alive ? m.streak : 0) + ' (best ' + Math.max(m.best_streak || 0, m.streak || 0) + ')')}</div>
      <div class="panel"><h2>Daily check-in</h2><p>${m.checked_in ? 'You checked in today. Come back tomorrow for a bigger reward.' : `Check in today for +${reward} bonus ZUBA. Day 7 of a streak gives +20 extra.`}</p><div class="pad"></div><button class="btn btn-solid" id="ck" ${m.checked_in ? 'disabled' : ''}>${m.checked_in ? 'Checked in' : 'Check in'}</button></div>
      <div class="panel"><h2>Daily tasks</h2><p class="muted" style="margin-bottom:8px">Tasks reset every day at midnight (GMT).</p>${T.map(([k, t, key, need, coins, gems]) => { const have = Math.min(daily(key), need), done = have >= need, claimed = daily('claim:' + k) > 0; return `<div class="rev" style="display:flex;gap:12px;align-items:center"><div style="flex:1"><b>${t}</b><br><small class="muted">${coins ? '+' + coins + ' bonus ZUBA' : '+' + gems + ' gem'} · ${have}/${need}</small><div class="bar"><b style="width:${have * 100 / need}%"></b></div></div>${claimed ? '<span class="tag2 ok">Claimed</span>' : `<button class="btn ${done ? 'btn-solid' : 'btn-ghost2'}" data-tk="${k}" ${done ? '' : 'disabled'}>${done ? 'Claim' : 'To do'}</button>`}</div>`; }).join('')}</div>
      <div class="panel"><h2>Special tasks</h2>${tasks.length ? tasks.map((t) => `<div class="rev"><b>${E(t.title)}</b> <span class="badge">${t.coins ? '+' + t.coins + ' ZUBA ' : ''}${t.gems ? '+' + t.gems + ' gem' : ''}</span><p>${E(t.descr || '')}</p><div class="row2" style="margin-top:8px">${t.claimed ? '<span class="tag2 ok">Claimed</span>' : `<button class="btn btn-solid" data-tstart="${t.id}" data-link="${E(FR.safeUrl(t.link || ''))}">Start</button><button class="btn btn-ghost2" data-tclaim="${t.id}">Claim</button>`}</div></div>`).join('') : '<p class="empty">No special tasks right now.</p>'}</div>`;
    },
    profile() {
      const m = me(), lock = !!(m.onboarded && m.name);
      return `<h1>Profile & settings</h1><p class="lede">Your pen name and full name are locked once set. To change them, email <a href="mailto:info@fictivaread.com" style="color:var(--rose);font-weight:600">info@fictivaread.com</a>.</p>
      <div class="panel" style="margin-top:0"><div class="me big"><div class="avatar lg">${av(m.avatar) || E((m.name || '?')[0].toUpperCase())}</div><div><input type="file" id="pav" accept="image/*" hidden><button class="btn btn-ghost2" id="pavb">Change photo</button><p class="muted" style="margin-top:6px">${m.vip ? '<span class="badge au">VIP</span> ' : ''}Member ID ${E(m.member_id || '')}</p></div></div>
      <div class="pad"></div><label class="fld"><span>Pen name</span><input value="${E(m.name)}" disabled></label><label class="fld"><span>Full name</span><input value="${E(m.full_name || '')}" disabled></label><label class="fld"><span>Email</span><input value="${E(m.email)}" disabled></label>
      <div class="two"><label class="fld"><span>Country</span><input id="pco" maxlength="60" value="${E(m.country || '')}" placeholder="Nigeria"></label><label class="fld"><span>State</span><input id="pst" maxlength="60" value="${E(m.state || '')}" placeholder="Lagos"></label></div>
      <label class="fld"><span>Bio</span><textarea id="bio" rows="3" maxlength="300" placeholder="Tell readers about yourself">${E(m.bio || '')}</textarea></label><button class="btn btn-solid" id="sbio">Save profile</button></div>
      <div class="panel"><h2>My activity</h2><div class="people"><a href="#following"><span><b>Followers and following</b><small>People you follow and who follows you</small></span></a><a href="#myreviews"><span><b>My reviews</b><small>Stories you rated</small></span></a><a href="#mycomments"><span><b>My comments</b><small>Your Community comments</small></span></a><a href="#stats"><span><b>Reading statistics</b><small>Chapters read, favourite genres</small></span></a><a href="#badges"><span><b>Badges</b><small>Milestones you unlocked</small></span></a><a href="#language"><span><b>Language</b><small>English</small></span></a></div></div>
      <div class="panel"><h2>Settings</h2><label class="row2"><input type="checkbox" id="adult" ${m.adult_ok ? 'checked' : ''}> Show 18+ stories (I confirm I am 18 or older)</label><div class="pad"></div><details class="faq"><summary>Community guidelines</summary><p>Be respectful. No hate, harassment or threats. No spam, scams or misleading links. Mark spoilers so others can enjoy the story. Respect authors' work and never repost it without permission. Report posts that break these rules. We review every report.</p></details><details class="faq"><summary>Terms and policy</summary><p>You own the stories you publish and give Fictiva Read permission to display them to readers. ZUBA, bonus ZUBA and gems have no cash value and cannot be transferred. Unlocked chapters stay available to you for as long as your account exists. We store your email, profile and reading activity to run the service, and never sell them.</p></details><details class="faq"><summary>About Fictiva Read</summary><p>Stories worth staying up for. A home for readers and the authors they love. Read free and premium stories, follow writers, join the conversation and publish your own.</p></details></div>
      <div class="panel"><h2>Account</h2><p style="color:var(--muted);margin-bottom:12px">Switching off your account stops you signing in. Your records are kept safely. Contact support to return.</p><div class="cta"><button class="btn btn-ghost2" id="out">Log out</button><button class="btn btn-ghost2" id="off">Switch off my account</button></div></div>`;
    },
    async following() {
      const m = me(), r = await A('connections', { name: m.name }).catch(() => ({ followers: [], following: [] }));
      const list = (rows, e) => (rows.length ? `<div class="people">${rows.map((p) => `<a href="/author/?name=${enc(p.name)}"><span class="avatar sm">${av(p.avatar) || E((p.name || '?')[0].toUpperCase())}</span><span><b>${E(p.name)}</b><small>${E(p.bio || 'Reader on Fictiva Read.')}</small></span></a>`).join('')}</div>` : `<p class="empty">${e}</p>`);
      return `<h1>Followers & following</h1><div class="panel" style="margin-top:0"><h2>Following (${r.following.length})</h2>${list(r.following, 'Follow authors to see their updates in the Community.')}</div><div class="panel"><h2>Followers (${r.followers.length})</h2>${list(r.followers, 'When people follow you, they will show up here.')}</div>`;
    },
    badges() {
      const d = D(), m = me(), cat = CAT, mine = books().filter((b) => b.author_id === m.id), best = Math.max(m.best_streak || 0, m.streak || 0);
      const B = [['📖', 'First Page', 'Start your first story', (d.progress || []).length > 0], ['🔥', 'On Fire', 'Reach a 3-day streak', best >= 3], ['⚡', 'Unstoppable', 'Reach a 7-day streak', best >= 7], ['📚', 'Collector', 'Save 5 stories', (d.library || []).length >= 5], ['💜', 'Superfan', 'Follow 3 authors', (d.follows || []).length >= 3], ['🔓', 'Supporter', 'Unlock a paid chapter or subscribe', (d.unlocks || []).length > 0 || (d.subs || []).length > 0], ['💬', 'Voice', 'Post in the Community', !!(cat && cat.posts.some((p) => p.author_id === m.id))], ['✍️', 'Storyteller', 'Publish a story', mine.length > 0]];
      return `<h1>Badges</h1><p class="lede">${B.filter((x) => x[3]).length} of ${B.length} unlocked.</p><div class="badges">${B.map(([i, t, s, on]) => `<div class="bdg ${on ? '' : 'off'}"><i>${i}</i><b>${t}</b><br><small class="muted">${s}</small><br>${on ? '<span class="tag2 ok">Unlocked</span>' : ''}</div>`).join('')}</div>`;
    },
    stats() {
      const m = me(), prog = D().progress || [], started = prog.map((p) => ({ p, b: byId(p.book_id) })).filter((x) => x.b), fin = started.filter(({ p, b }) => p.chapter >= b.chapters).length, g = {};
      started.forEach(({ p, b }) => (g[b.genre] = (g[b.genre] || 0) + p.chapter));
      const top = Object.entries(g).sort((a, b) => b[1] - a[1]).slice(0, 5), mx = top.length ? top[0][1] : 1, read = m.chapters_read > 0 ? m.chapters_read : prog.reduce((a, p) => a + p.chapter, 0);
      return `<h1>Reading statistics</h1><div class="cards">${card('Chapters read', read, true)}${card('Stories started', started.length)}${card('Stories finished', fin)}${card('Day streak', `${m.streak_alive ? m.streak : 0} (best ${Math.max(m.best_streak || 0, m.streak || 0)})`)}</div><div class="panel"><h2>What you read most</h2>${top.length ? top.map(([k, v]) => `<div style="margin:10px 0"><div style="display:flex;justify-content:space-between"><b>${E(k)}</b><span class="muted">${v} chapters</span></div><div class="bar"><b style="width:${v * 100 / mx}%"></b></div></div>`).join('') : '<p class="empty">Start a story and your favourite genres will show up here.</p>'}</div>`;
    },
    language() {
      const cur = (() => { try { return localStorage.getItem('fr_lang') || 'English'; } catch { return 'English'; } })();
      return `<h1>Language</h1><div class="panel" style="margin-top:0">${[['English', 1], ['Français', 0], ['Yorùbá', 0], ['Igbo', 0], ['Hausa', 0], ['Kiswahili', 0]].map(([l, ok]) => `<div class="rev" style="display:flex;justify-content:space-between;align-items:center"><div><b style="${ok ? '' : 'color:var(--muted)'}">${l}</b>${ok ? '' : '<br><small class="muted">Coming soon</small>'}</div>${cur === l ? '<span class="tag2 ok">Selected</span>' : `<button class="btn btn-ghost2 sm" data-lang="${l}" data-ok="${ok}">Select</button>`}</div>`).join('')}</div>`;
    },
    async myreviews() {
      const rows = (D().my_reviews || []).map((r) => ({ r, b: byId(r.book_id) })).filter((x) => x.b);
      return `<h1>My reviews</h1><div class="panel" style="margin-top:0">${rows.length ? rows.map(({ r, b }) => `<div class="rev"><a href="/book/?id=${enc(b.id)}"><b>${E(b.title)}</b></a> <span class="stars">${FRM.stars(r.rating)}</span><p>${E(r.body || '')}</p><small class="muted">${ago(r.created_at)}</small></div>`).join('') : '<p class="empty"><b>No reviews yet.</b><br>Rate a story from its page and your reviews will be kept here.</p>'}</div>`;
    },
    async mycomments() {
      const cat = await catalog(true), mineC = cat.comments.filter((c) => c.mine);
      return `<h1>My comments</h1><div class="panel" style="margin-top:0">${mineC.length ? mineC.map((c) => { const p = cat.posts.find((x) => x.id === c.post_id); return `<div class="rev"><p>${E(c.body)}</p>${p ? `<small class="muted">On ${E(p.author)}'s post: ${E(p.body.slice(0, 80))}${p.body.length > 80 ? '…' : ''}</small>` : ''}</div>`; }).join('') : '<p class="empty"><b>No comments yet.</b><br>Join a conversation in the Community and your comments will be kept here.</p>'}</div>`;
    },
    support() {
      const faq = [['What are ZUBA and bonus ZUBA?', 'ZUBA unlock paid chapters and are bought in the wallet. Bonus ZUBA are free ZUBA you earn from check-ins, tasks and gems. Bonus ZUBA are always spent first.'], ['What is a Tier story?', 'A Tier story is read by a monthly subscription to that one book. Pay once and read every chapter for 30 days. We remind you before it ends.'], ['What is Wait For Free?', 'Every 23 hours you can open one locked chapter in each ZUBA story without paying.'], ['Do I keep chapters I unlocked?', 'Yes. A chapter you unlock stays yours, even if the author later changes how the story is sold.'], ['How do I publish a story?', 'Open Author Studio from the menu, tap Start a new story, add your chapters and submit it to our editors.']];
      const mail = CFG.supportEmail || 'info@fictivaread.com';
      return `<h1>Help & guidelines</h1><p class="lede">Email <a href="mailto:${E(mail)}" style="color:var(--rose);font-weight:600">${E(mail)}</a> for anything you need.${me().member_id ? ` Include your member ID <b>${E(me().member_id)}</b> so we can find your account quickly.` : ''}</p><div class="panel" style="margin-top:0"><h2>Common questions</h2><div class="faq">${faq.map(([q, a]) => `<details><summary>${q}</summary><p>${a}</p></details>`).join('')}</div></div><div class="panel"><h2>Content guidelines</h2><p style="white-space:pre-line">${E(CFG.guidelines || 'Our content guidelines will be published here soon.')}</p></div>`;
    },
    /* ---------- community ---------- */
    async community() {
      const cat = await catalog(true), m = me(), likes = new Set((D().likes || []).map((x) => x.post_id || x)), fol = new Set((D().follows || []).map((x) => x.author || x));
      let posts = cat.posts; if (C.filter === 'following') posts = posts.filter((p) => fol.has(p.author));
      const votesOf = (id) => cat.votes.filter((v) => v.post_id === id), post = (p) => {
        const cs = cat.comments.filter((c) => c.post_id === p.id), vs = votesOf(p.id), tot = vs.reduce((a, v) => a + v.n, 0), mineP = p.author_id === m.id, voted = vs.some((v) => v.mine), open = C.open.has(p.id);
        return `<div class="post ${p.pinned ? 'pin' : ''}"><div class="who"><a href="/author/?name=${enc(p.author)}" class="avatar sm">${E((p.author || '?')[0].toUpperCase())}</a><div><a href="/author/?name=${enc(p.author)}"><b>${E(p.author)}</b></a><br><small class="muted">${ago(p.created_at)}${p.pinned ? ' · 📌 Pinned' : ''}</small></div>${!mineP && p.author !== m.name ? `<button class="btn btn-ghost2 sm" style="margin-left:auto" data-cf="${E(p.author)}">${fol.has(p.author) ? 'Unfollow' : 'Follow'}</button>` : ''}</div><p style="white-space:pre-line">${E(p.body)}</p>
        ${(p.poll_options || []).length ? `<div class="poll">${p.poll_options.map((o) => { const n = (vs.find((v) => v.option === o) || {}).n || 0, pct = tot ? Math.round(n * 100 / tot) : 0; return `<button data-vote="${p.id}" data-opt="${E(o)}" ${voted ? 'disabled' : ''}><i style="width:${voted ? pct : 0}%"></i><span><b>${E(o)}</b>${voted ? `<b>${pct}%</b>` : ''}</span></button>`; }).join('')}</div>` : ''}
        <div class="acts"><button data-like="${p.id}" class="${likes.has(p.id) ? 'on' : ''}">♥ ${p.likes || 0}</button><button data-copen="${p.id}">💬 ${cs.length}</button>${mineP ? `<button data-pin="${p.id}">${p.pinned ? 'Unpin' : 'Pin to top'}</button><button data-del="${p.id}">Delete post</button>` : `<button data-rep="${p.id}">Report post</button>`}</div>
        ${open ? `<div class="cm-list">${cs.length ? cs.map((c) => `<div class="cm-item"><b>${E(c.author)}</b><p>${E(c.body)}</p></div>`).join('') : '<p class="muted">Be the first to comment.</p>'}<form class="cm-form" data-cform="${p.id}"><input maxlength="1000" placeholder="Add a comment" autocomplete="off"><button class="btn btn-solid">Post</button></form></div>` : ''}</div>`;
      };
      return `<h1>Community</h1><p class="lede">Be kind. No spam, hate or spoilers without a warning.</p><div class="lib-top"><div class="seg">${[['all', 'All'], ['following', 'Following']].map(([k, l]) => `<button data-cfl="${k}" class="${C.filter === k ? 'on' : ''}">${l}</button>`).join('')}</div><button class="btn btn-solid" id="cnew">${C.compose ? 'Close' : 'New post'}</button></div>
      ${C.compose ? `<form id="cpost" class="panel stack" style="margin-top:0"><textarea id="cpb" rows="4" maxlength="2000" placeholder="Start the conversation"></textarea><div id="cpo" class="stack"></div><div class="row2"><button type="button" class="btn btn-ghost2 sm" id="cpa">+ Add poll option</button><label class="row2"><input type="checkbox" id="cpc"> Add cover</label></div><div class="cta"><button class="btn btn-solid" type="submit">Post</button></div></form>` : ''}
      ${posts.length ? posts.map(post).join('') : C.filter === 'following' ? '<div class="panel"><p class="empty"><b>Nothing from your authors yet.</b><br>Follow authors to see their updates here.</p></div>' : '<div class="panel"><p class="empty"><b>Start the conversation.</b><br>Be the first to post.</p></div>'}`;
    },
    /* ---------- author tools ---------- */
    async 'a-stats'() {
      const s = await author('state'), live = s.live || [], mine = books().filter((b) => b.author_id === me().id), words = live.reduce((a, b) => a + Math.round((b.chars || 0) / 6), 0), chapters = live.reduce((a, b) => a + (b.chapters || 0), 0), reads = mine.reduce((a, b) => a + (b.reads || 0), 0);
      return `<h1>Writing statistics</h1><div class="cards">${card('Words published', FR.compact(words), true)}${card('Chapters', chapters)}${card('Total reads', FR.compact(reads))}${card('Live stories', mine.length)}</div><div class="panel"><h2>By story</h2>${tbl(['Story', 'Reads', 'Chapters'], mine.map((b) => `<tr><td>${E(b.title)}</td><td>${FR.compact(b.reads || 0)}</td><td>${b.chapters}</td></tr>`))}</div>`;
    },
    async 'a-promo'() {
      const s = await author('state'), live = s.live || [], mine = books().filter((b) => b.author_id === me().id);
      return `<h1>Promotions</h1><p class="lede">Where the editors feature your stories across Fictiva Read.</p><div class="panel" style="margin-top:0">${mine.length ? mine.map((b) => { const l = live.find((x) => x.id === b.id), slots = (l && l.slots) || []; return `<div class="rev" style="display:flex;gap:12px"><div style="width:52px">${cov(b)}</div><div><b>${E(b.title)}</b><div class="chips" style="margin-top:6px">${slots.length ? slots.map((x) => `<span class="chip">${E(x)}</span>`).join('') : '<span class="muted">Not in a promotion slot yet. Keep writing and growing your readers.</span>'}</div></div></div>`; }).join('') : '<p class="empty"><b>Nothing to promote yet.</b><br>Once a story is live, the editors can feature it across Fictiva Read.</p>'}</div>`;
    },
    async 'a-news'() {
      const s = await author('state'), rows = s.announcements || [];
      return `<h1>Author announcements</h1><div class="panel" style="margin-top:0">${rows.length ? rows.map((x) => `<div class="rev"><b>${E(x.title)}</b><p>${E(x.body)}</p><small class="muted">${ago(x.created_at)}</small></div>`).join('') : '<p class="empty"><b>No announcements.</b><br>News and updates from the editorial team appear here.</p>'}</div>`;
    },
  };

  /* ---------- events ---------- */
  const bind = (route) => {
    if (route === 'library') {
      $$('[data-lt]').forEach((b) => (b.onclick = () => { L.tab = b.dataset.lt; L.edit = false; L.sel.clear(); show(); }));
      $$('[data-lf]').forEach((b) => (b.onclick = () => { L.f = b.dataset.lf; show(); }));
      const ed = $('#ledit'); if (ed) ed.onclick = () => { L.edit = !L.edit; L.sel.clear(); show(); };
      $$('[data-pick]').forEach((a) => (a.onclick = (e) => { e.preventDefault(); const id = a.dataset.pick; L.sel.has(id) ? L.sel.delete(id) : L.sel.add(id); show(); }));
      const rm = $('#lrm'); if (rm) rm.onclick = async () => { for (const id of L.sel) { try { await A('library', { bookId: id }); } catch {} } L.sel.clear(); L.edit = false; FR.toast('Removed from your library'); refresh(); };
    }
    $$('[data-wf]').forEach((b) => (b.onclick = async () => { const r = await act('wait-free', { bookId: b.dataset.wf }); if (r) { FR.toast('Chapter ' + r.chapter + ' is unlocked'); } }));
    const vd = $('#vipd'); if (vd) vd.onclick = () => act('vip-daily', {}, '30 bonus ZUBA added');
    $$('[data-xg]').forEach((b) => (b.onclick = () => act('exchange', { gems: +b.dataset.xg }, 'Exchanged for bonus ZUBA')));
    $$('[data-tk]').forEach((b) => (b.onclick = () => act('task', { task: b.dataset.tk }, 'Reward added to your wallet')));
    $$('[data-lang]').forEach((b) => (b.onclick = () => { if (b.dataset.ok === '1') { try { localStorage.setItem('fr_lang', b.dataset.lang); } catch {} FR.toast('Language saved'); show(); } else FR.toast(b.dataset.lang + ' is coming soon. The site is in English for now.'); }));
    const pb = $('#pavb'); if (pb) { pb.onclick = () => $('#pav').click(); $('#pav').onchange = async () => { try { const d = await ctx.fileB64($('#pav').files[0], 800000); const r = await A('upload', { data: d, mime: 'image/jpeg' }); await A('profile', { avatar: r.id }); FR.toast('Photo updated'); refresh(); } catch (e) { FR.toast(e.message); } }; }
    const sp = $('#sbio'); if (sp && route === 'profile') sp.onclick = async () => { await act('profile', { bio: $('#bio').value, country: $('#pco').value, state: $('#pst').value }, 'Profile saved'); };
    const lo = $('#out'); if (lo) lo.onclick = () => FR.logout();
    if (route === 'community') {
      $$('[data-cfl]').forEach((b) => (b.onclick = () => { C.filter = b.dataset.cfl; show(); }));
      const nw = $('#cnew'); if (nw) nw.onclick = () => { C.compose = !C.compose; show(); };
      const cp = $('#cpost'); if (cp) {
        $('#cpa').onclick = () => { const box = $('#cpo'); if (box.children.length < 4) { const i = document.createElement('input'); i.maxLength = 80; i.placeholder = 'Poll option ' + (box.children.length + 1); box.appendChild(i); } };
        cp.onsubmit = async (e) => { e.preventDefault(); const body = $('#cpb').value.trim(); if (!body) return FR.toast('Write something first.'); const poll = $$('#cpo input').map((i) => i.value.trim()).filter(Boolean); if ($$('#cpo input').length && poll.length < 2) return FR.toast('A poll needs at least two options.'); const r = await act('post', { body, ...(poll.length >= 2 ? { poll } : {}), cover: $('#cpc').checked }, 'Posted', false); if (r) { C.compose = false; show(); } };
      }
      const re = async (action, body, msg) => { const r = await act(action, body, msg, false); if (r) { await catalog(true); show(); } };
      $$('[data-like]').forEach((b) => (b.onclick = () => re('like', { postId: b.dataset.like })));
      $$('[data-copen]').forEach((b) => (b.onclick = () => { const id = b.dataset.copen; C.open.has(id) ? C.open.delete(id) : C.open.add(id); show(); }));
      $$('[data-cform]').forEach((f) => (f.onsubmit = (e) => { e.preventDefault(); const t = $('input', f).value.trim(); if (t) re('comment', { postId: f.dataset.cform, text: t }, 'Comment posted'); }));
      $$('[data-vote]').forEach((b) => (b.onclick = () => re('vote', { postId: b.dataset.vote, option: b.dataset.opt }, 'Vote counted')));
      $$('[data-pin]').forEach((b) => (b.onclick = () => re('pin', { postId: b.dataset.pin })));
      $$('[data-del]').forEach((b) => (b.onclick = () => confirm('Delete this post?') && re('delete-post', { postId: b.dataset.del }, 'Post deleted')));
      $$('[data-rep]').forEach((b) => (b.onclick = () => { const why = prompt('Why are you reporting this post?', 'Breaks the community rules'); if (why) re('report', { postId: b.dataset.rep, reason: why }, 'Thanks. We will review this post.'); }));
      $$('[data-cf]').forEach((b) => (b.onclick = () => act('follow', { author: b.dataset.cf }, 'Updated')));
    }
  };
  const nav = {
    reader: [['home', 'Overview'], ['library', 'My library'], ['waitfree', 'Wait for free'], ['community', 'Community'], ['wallet', 'ZUBA wallet'], ['vip', 'VIP & memberships'], ['gems', 'Gems'], ['rewards', 'Rewards & tasks'], ['inbox', 'Notifications'], ['following', 'Followers & following'], ['myreviews', 'My reviews'], ['mycomments', 'My comments'], ['stats', 'Reading statistics'], ['badges', 'Badges'], ['profile', 'Profile & settings'], ['language', 'Language']],
    author: [['a-write', 'Author Studio'], ['a-home', 'Earnings'], ['a-details', 'Details & payouts'], ['a-contracts', 'Contracts'], ['a-cal', 'Writing calendar'], ['a-stats', 'Writing statistics'], ['a-promo', 'Promotions'], ['a-news', 'Announcements'], ['a-reviews', 'Reader reviews'], ['a-msgs', 'Messages']],
  };
  return { V, bind, nav, catalog };
};
