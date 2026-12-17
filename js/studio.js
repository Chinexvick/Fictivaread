/* Author Studio: write stories, chapters and manuscripts on the website. Same account, same data and same rules as the app. */
window.FRStudio = (ctx) => {
  const { FR, E, A, author, CFG, me, books, byId, refresh, goto } = ctx;
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const MIN = 500, MAX = 2000, NEED = 10000;
  if (me() && me().author_guidelines_ok === false && window.FRGuide) FRGuide.show('author', CFG.authorGuidelines || CFG.guidelines, FR);
  const wc = (t) => { t = String(t || '').trim(); return t ? t.split(/\s+/).length : 0; };
  const GENRES = () => [...(CFG.genres || ['Romance', 'Fantasy', 'Mafia', 'Werewolf']), 'Other'];
  const RATINGS = () => CFG.ratings || [{ id: 'all', label: 'All ages', note: '' }, { id: '13+', label: '13+ Teen', note: '' }, { id: '16+', label: '16+', note: '' }, { id: '18+', label: '18+ Adult', note: '' }];
  const WARN = () => CFG.warnings || [];
  const TAGS = ['Enemies to Lovers', 'Slow Burn', 'Second Chance', 'Contract Marriage', 'Fake Dating', 'Alpha Male', 'Strong Heroine', 'Betrayal', 'Secret Identity', 'Billionaire', 'Mate Bond', 'Found Family', 'Love Triangle', 'Revenge', 'Happy Ending', 'Plot Twist'];
  const STATUS = { draft: ['Draft', ''], submitted: ['Submitted', 'info'], resubmitted: ['Resubmitted', 'info'], under_review: ['Under review', 'warn'], revisions: ['Needs changes', 'warn'], rejected: ['Not accepted', 'bad'], se_approved: ['Final check', 'info'], approved: ['Approved', 'ok'] };
  const stat = (s) => { const [t, k] = STATUS[s] || [s, '']; return `<span class="tag2 ${k}">${E(t)}</span>`; };
  const editable = (m) => m && ['draft', 'revisions', 'rejected'].includes(m.status);
  let AS = null, ST = { tab: 'details', chapter: null, imp: null, live: null };
  const state = async (fresh) => (AS = !fresh && AS ? AS : await author('state'));
  const invalidate = () => { AS = null; };
  const sel = (id, opts, val) => `<select id="${id}">${opts.map(([v, l]) => `<option value="${E(v)}" ${v === val ? 'selected' : ''}>${E(l)}</option>`).join('')}</select>`;
  const field = (label, inner, hint) => `<label class="fld"><span>${label}</span>${inner}${hint ? `<small class="hint">${hint}</small>` : ''}</label>`;
  const coverImg = (id, title) => (id ? `<img src="${FR.assetUrl(id)}" alt="Cover of ${E(title)}">` : FR.cover({ title: title || 'Your title', author: me().name, genre: 'Romance', colors: null }));
  const fileB64 = (file, max = 1000000) => new Promise((ok, no) => {
    if (!file) return no(new Error('Choose a picture first.'));
    const rd = new FileReader(); rd.onerror = () => no(new Error('Could not read that picture.'));
    rd.onload = () => { const im = new Image(); im.onerror = () => no(new Error('That file is not a picture.')); im.onload = () => {
      let k = Math.min(1, 1400 / Math.max(im.width, im.height)), q = 0.85, d;
      for (let i = 0; i < 6; i++) { const c = document.createElement('canvas'); c.width = Math.round(im.width * k); c.height = Math.round(im.height * k); c.getContext('2d').drawImage(im, 0, 0, c.width, c.height); d = c.toDataURL('image/jpeg', q).split(',')[1]; if (d.length < max) return ok(d); k *= 0.8; q -= 0.08; }
      no(new Error('That picture is too large. Try a smaller one.')); }; im.src = rd.result; };
    rd.readAsDataURL(file);
  });
  const upload = async (file) => { const d = await fileB64(file, 800000); const r = await A('upload', { data: d, mime: 'image/jpeg' }); return r.id; };

  /* ---------- manuscript file reader: .docx and .txt, cut into chapters of 500 to 2,000 words ---------- */
  async function readZipEntry(buf, name) {
    const v = new DataView(buf), u8 = new Uint8Array(buf); let e = -1;
    for (let i = buf.byteLength - 22; i >= Math.max(0, buf.byteLength - 66000); i--) if (v.getUint32(i, true) === 0x06054b50) { e = i; break; }
    if (e < 0) throw new Error('That does not look like a Word (.docx) file.');
    let p = v.getUint32(e + 16, true); const n = v.getUint16(e + 10, true);
    for (let k = 0; k < n; k++) {
      if (v.getUint32(p, true) !== 0x02014b50) break;
      const method = v.getUint16(p + 10, true), csize = v.getUint32(p + 20, true), nl = v.getUint16(p + 28, true), xl = v.getUint16(p + 30, true), cl = v.getUint16(p + 32, true), off = v.getUint32(p + 42, true);
      const nm = new TextDecoder().decode(u8.subarray(p + 46, p + 46 + nl));
      if (nm === name) {
        const lnl = v.getUint16(off + 26, true), lxl = v.getUint16(off + 28, true), start = off + 30 + lnl + lxl, data = u8.subarray(start, start + csize);
        if (method === 0) return new TextDecoder().decode(data);
        if (typeof DecompressionStream === 'undefined') throw new Error('Your browser cannot open .docx files. Save the manuscript as .txt and upload that instead.');
        const ds = new DecompressionStream('deflate-raw'), w = ds.writable.getWriter(); w.write(data); w.close();
        return new TextDecoder().decode(await new Response(ds.readable).arrayBuffer());
      }
      p += 46 + nl + xl + cl;
    }
    throw new Error('That does not look like a Word (.docx) file.');
  }
  const unesc = (s) => s.replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'");
  async function fileText(file) {
    if (file.size > 8 * 1024 * 1024) throw new Error('That file is too large. Keep it under 8 MB.');
    const buf = await file.arrayBuffer();
    if (/\.docx$/i.test(file.name)) {
      const xml = await readZipEntry(buf, 'word/document.xml'), out = [];
      for (const para of xml.split('</w:p>')) { let b = ''; for (const m of para.matchAll(/<w:t[^>]*>([^<]*)<\/w:t>|<w:tab\/>|<w:br\/>/g)) b += m[1] != null ? m[1] : m[0] === '<w:tab/>' ? ' ' : '\n'; b = unesc(b).trim(); if (b) out.push(b); }
      return out.join('\n\n');
    }
    if (/\.txt$/i.test(file.name)) return new TextDecoder('utf-8').decode(buf);
    throw new Error('Choose a .docx or .txt file.');
  }
  const HEAD = /^(chapter|ch\.?|part)\s+([0-9]+|[ivxlc]+|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty)\b/i;
  function split(raw) {
    const paras = raw.replace(/\r/g, '').split(/\n\s*\n|\n/).map((x) => x.trim()).filter(Boolean), TARGET = 1000;
    const sections = [], has = paras.filter((p) => p.length < 80 && HEAD.test(p)).length >= 2;
    if (has) { let t = '', cur = []; for (const p of paras) { if (p.length < 80 && HEAD.test(p)) { if (cur.length) sections.push([t, cur]); t = p; cur = []; } else cur.push(p); } if (cur.length) sections.push([t, cur]); } else sections.push(['', paras]);
    const pieces = [];
    for (const [title, ps] of sections) {
      const total = ps.reduce((a, p) => a + wc(p), 0);
      if (total <= MAX) { pieces.push([title, ps.join('\n\n')]); continue; }
      const n = Math.ceil(total / TARGET), per = Math.ceil(total / n); let buf = [], count = 0, first = true;
      const flush = () => { if (!buf.length) return; pieces.push([first ? title : '', buf.join('\n\n')]); first = false; buf = []; count = 0; };
      for (let p of ps) { let w = wc(p); while (w > MAX) { const parts = p.split(/\s+/); flush(); pieces.push([first ? title : '', parts.slice(0, TARGET).join(' ')]); first = false; p = parts.slice(TARGET).join(' '); w = wc(p); } if (count + w > MAX || (count >= per && count >= MIN)) flush(); buf.push(p); count += w; }
      flush();
    }
    const out = [];
    for (const pc of pieces) { const last = out[out.length - 1]; if (last && (wc(pc[1]) < MIN || wc(last[1]) < MIN) && wc(last[1]) + wc(pc[1]) <= MAX) last[1] += '\n\n' + pc[1]; else out.push([...pc]); }
    return out.map(([title, body]) => ({ title: title.slice(0, 120), body }));
  }
  const impTable = (chs, base) => `<div class="tbl-wrap"><table class="tbl"><thead><tr><th>#</th><th>Title</th><th>Words</th><th></th></tr></thead><tbody>${chs.map((c, i) => { const w = wc(c.body), ok = w >= MIN && w <= MAX; return `<tr><td>${base + i + 1}</td><td>${E(c.title || 'Untitled')}</td><td>${w.toLocaleString()}</td><td>${ok ? '<span class="tag2 ok">Ready</span>' : `<span class="tag2 bad">${w < MIN ? 'Too short' : 'Too long'}</span>`}</td></tr>`; }).join('')}</tbody></table></div>`;

  /* ---------- overview ---------- */
  async function overview() {
    const s = await state(true), ms = s.manuscripts || [], mine = books().filter((b) => b.author_id === me().id), kyc = s.kyc;
    const sub = (m) => { const n = (s.chapters || []).filter((c) => c.ms_id === m.id); const w = n.reduce((a, c) => a + (c.words || 0), 0); return `${n.length} chapter${n.length === 1 ? '' : 's'} · ${w.toLocaleString()} words`; };
    const need = !kyc ? `<div class="note warn"><b>One thing before you submit.</b> Add your author details so we can verify you and pay you. <a href="#a-details">Add details</a></div>` : kyc.status === 'rejected' ? `<div class="note bad"><b>Your author details need attention.</b> ${E(kyc.note || '')} <a href="#a-details">Update details</a></div>` : '';
    const news = (s.announcements || []).slice(0, 2).map((a) => `<div class="note"><b>${E(a.title)}</b><br>${E(a.body)}</div>`).join('');
    return `<h1>Author Studio</h1><p class="lede">Write your story, upload your manuscript and send it to our editors. Everything here is the same as in the app.</p>${need}${news}
    <div class="cta" style="margin:6px 0 18px"><a class="btn btn-solid btn-lg" href="#a-write/new">Start a new story</a></div>
    <div class="panel" style="margin-top:0"><h2>Stories in progress</h2>${ms.length ? `<div class="stories">${ms.map((m) => `<a class="story" href="#a-write/${m.status === 'approved' && m.book_id ? 'book:' + E(m.book_id) : E(m.id)}"><div class="cov">${coverImg(m.cover_asset, m.title)}</div><div><h3>${E(m.title)}</h3><p>${stat(m.status)} ${m.unpublished ? '<span class="tag2 warn">Unpublished</span>' : ''} ${m.is_short ? '<span class="tag2">Short story</span>' : ''}</p><p class="muted">${sub(m)}</p><p class="muted">Edited ${FR.ago(m.updated_at)}</p></div></a>`).join('')}</div>` : '<p class="empty">No stories yet. Start your first one above.</p>'}</div>
    <div class="panel"><h2>Published stories</h2>${mine.length ? `<div class="stories">${mine.map((b) => `<a class="story" href="#a-write/book:${E(b.id)}"><div class="cov">${FR.cover(b)}</div><div><h3>${E(b.title)}</h3><p><span class="tag2 ok">${E(b.status)}</span></p><p class="muted">${b.chapters} chapters</p><p class="muted">Add chapters or edit details</p></div></a>`).join('')}</div>` : '<p class="empty">Stories that editors approve appear here, ready for new chapters.</p>'}</div>
    <div class="panel"><h2>Writing rules</h2><ul class="ticks2"><li>Each chapter must be between ${MIN} and ${MAX.toLocaleString()} words.</li><li>Novels need at least ${NEED.toLocaleString()} words before you can apply for a contract. Short stories are exempt.</li><li>Add a synopsis, a plot outline and your main characters before you submit.</li><li>Only publish work you wrote yourself.</li></ul></div>`;
  }

  /* ---------- manuscript editor ---------- */
  async function manuscript(id) {
    const s = await state(true);
    let m = id === 'new' ? { id: '', title: '', genre: 'Romance', genre_other: '', age_rating: '16+', warnings: [], blurb: '', tags: [], mono: 'free', free_chapters: 0, tier_naira: 299, cover_asset: null, is_short: false, fanfiction: false, fan_universe: '', fan_chars: '', outline: '', characters: '', ai_use: 'none', status: 'draft' } : (s.manuscripts || []).find((x) => x.id === id);
    if (!m) return `<p class="empty">That story was not found. <a href="#a-write">Back to Author Studio</a></p>`;
    if (m.status === 'approved' && m.book_id && byId(m.book_id)) { setTimeout(() => { location.hash = '#a-write/book:' + m.book_id; }, 0); return `<p class="empty">Opening your story…</p>`; }
    const chs = (s.chapters || []).filter((c) => c.ms_id === m.id).sort((a, b) => a.n - b.n), total = chs.reduce((a, c) => a + (c.words || 0), 0), ed = id === 'new' || editable(m);
    const tabs = id === 'new' ? '' : `<div class="tabs">${[['details', 'Details'], ['chapters', `Chapters (${chs.length})`], ['submit', 'Submit']].map(([k, l]) => `<button type="button" data-tab="${k}" class="${ST.tab === k ? 'on' : ''}">${l}</button>`).join('')}</div>`;
    const notes = (s.events || []).filter((e) => e.ms_id === m.id && e.note);
    const feedback = notes.length && ['revisions', 'rejected'].includes(m.status) ? `<div class="note warn"><b>Feedback from our editors</b>${notes.slice(0, 3).map((e) => `<p style="margin-top:6px">${E(e.note)}<br><small class="muted">${FR.ago(e.created_at)}</small></p>`).join('')}</div>` : '';
    const lock = !ed ? `<div class="note"><b>This story is with the editors.</b> You can read it, but it cannot be changed until they reply.</div>` : '';
    let body = '';
    if (id === 'new' || ST.tab === 'details') {
      const tags = m.tags || [], gOpts = GENRES().map((g) => [g, g]);
      const knownG = GENRES().includes(m.genre) ? m.genre : 'Other';
      body = `<form id="msf" class="stack" ${ed ? '' : 'inert'}>
      ${field('Title', `<input id="mt" maxlength="120" value="${E(m.title)}" placeholder="A title readers cannot resist" required>`)}
      <div class="two">${field('Genre', sel('mg', gOpts, knownG))}${field('Your own genre', `<input id="mgo" maxlength="24" value="${E(m.genre_other || (knownG === 'Other' ? m.genre : ''))}" placeholder="Only if you chose Other">`)}</div>
      <fieldset class="fld"><span>Age rating</span><div class="radios">${RATINGS().map((r) => `<label class="rad"><input type="radio" name="mr" value="${E(r.id)}" ${m.age_rating === r.id ? 'checked' : ''}><b>${E(r.label)}</b><small>${E(r.note || '')}</small></label>`).join('')}</div></fieldset>
      <fieldset class="fld"><span>Content warnings</span><div class="chips">${WARN().map((w) => `<label class="chip"><input type="checkbox" name="mw" value="${E(w)}" ${(m.warnings || []).includes(w) ? 'checked' : ''}>${E(w)}</label>`).join('')}</div></fieldset>
      ${field('Synopsis', `<textarea id="msb" rows="5" maxlength="2000" placeholder="The hook, the stakes and a question readers need answered.">${E(m.blurb)}</textarea>`, 'At least 20 characters. This is what readers see on the story page.')}
      <fieldset class="fld"><span>Tags <small class="muted">(up to 12)</small></span><input id="mtag" maxlength="200" value="${E(tags.join(', '))}" placeholder="Enemies to Lovers, Slow Burn"><div class="chips sug">${TAGS.map((t) => `<button type="button" class="chip btn-tag" data-tag="${E(t)}">+ ${E(t)}</button>`).join('')}</div></fieldset>
      ${field('Plot outline', `<textarea id="mo" rows="6" maxlength="8000" placeholder="Main events from beginning to end.">${E(m.outline)}</textarea>`, 'At least 50 characters. Editors read this to understand where the story goes.')}
      ${field('Main characters', `<textarea id="mc" rows="5" maxlength="8000" placeholder="Name, role and what each one wants.">${E(m.characters)}</textarea>`, 'At least 30 characters.')}
      ${field('Did you use AI tools?', sel('mai', [['none', 'No, I wrote it myself'], ['assisted', 'AI helped (ideas or editing)'], ['generated', 'Parts were written by AI']], m.ai_use || 'none'))}
      <fieldset class="fld"><span>How readers pay</span><div class="two">${field('Model', sel('mm', [['free', 'Free: every chapter is free'], ['coins', 'ZUBA: some chapters free, then pay per chapter'], ['tier', 'Tier: readers pay a monthly subscription to read']], m.mono))}${field('Free chapters', `<input id="mf2" type="number" min="0" max="20" value="${m.free_chapters || 0}">`)}</div><div id="tiere" style="display:${m.mono === 'tier' ? 'block' : 'none'}">${field('Monthly subscription price (USD)', `<input id="mti" type="number" step="0.01" min="0.99" max="99.99" value="${((m.tier_naira || 299) / 100).toFixed(2)}">`, 'Readers pay this every month to read the whole story. Anyone can change or cancel at the end of the month.')}</div><small class="hint">Chapters cost 20 ZUBA each in ZUBA mode. You earn a share of every ZUBA spent on your story.</small></fieldset>
      <label class="rad one"><input type="checkbox" id="ms" ${m.is_short ? 'checked' : ''}><b>This is a short story</b><small>Short stories finish in one go and do not need ${NEED.toLocaleString()} words.</small></label>
      <label class="rad one"><input type="checkbox" id="mfan" ${m.fanfiction ? 'checked' : ''} data-had="${m.fan_accepted_at ? 1 : 0}"><b>This is fan fiction</b><small>A story set in someone else's world or with their characters. You will read and accept our fan fiction rules first.</small></label>
      <div id="mfanbox" ${m.fanfiction ? '' : 'hidden'}><div class="two">${field('Original universe or source', `<input id="mfu" maxlength="160" value="${E(m.fan_universe || '')}" placeholder="Name of the book, show, anime or game">`)}${field('Characters used', `<input id="mfc" maxlength="400" value="${E(m.fan_chars || '')}" placeholder="Character names, separated by commas">`)}</div><p class="muted">Fan fiction is unofficial. It is free to read and can only be monetized with approval.</p></div>
      <fieldset class="fld"><span>Cover</span><div class="coverrow"><div class="cov" id="mcv">${coverImg(m.cover_asset, m.title)}</div><div><input type="file" id="mcf" accept="image/*" hidden><button type="button" class="btn btn-ghost2" id="mcb">Upload cover</button><p class="muted" style="margin-top:8px">A tall picture works best. We shrink it for you.</p></div></div></fieldset>
      <div class="cta"><button class="btn btn-solid btn-lg" type="submit">${id === 'new' ? 'Create story' : 'Save details'}</button>${id !== 'new' ? '<button type="button" class="btn btn-ghost2 btn-lg" id="mdel">Delete story</button>' : ''}</div></form>`;
    } else if (ST.tab === 'chapters') body = await chaptersTab(m, chs, ed);
    else body = await submitTab(m, chs, total, ed, s);
    return `<p class="crumb"><a href="#a-write">Author Studio</a> / ${E(m.title || 'New story')}</p><h1>${E(m.title || 'New story')} ${id === 'new' ? '' : stat(m.status)}</h1>${lock}${feedback}${tabs}${body}`;
  }

  async function chaptersTab(m, chs, ed) {
    if (ST.chapter != null) {
      let c = { title: '', body: '' };
      if (ST.chapter > 0) { try { c = await author('ms-chapter-get', { id: m.id, n: ST.chapter }); } catch (e) { c = { title: '', body: '' }; } }
      else { try { const d = JSON.parse(localStorage.getItem('fr_draft_' + m.id) || 'null'); if (d) c = d; } catch {} }
      const n = ST.chapter || chs.length + 1;
      return `<div class="panel" style="margin-top:0"><h2>${ST.chapter ? 'Edit chapter ' + ST.chapter : 'Chapter ' + n}</h2><div class="stack">${field('Chapter title', `<input id="ct" maxlength="120" value="${E(c.title)}" placeholder="Optional">`)}<div class="ed"><textarea id="cb" ${ed ? '' : 'readonly'} placeholder="Start writing. Press Enter twice for a new paragraph.">${E(c.body)}</textarea><div class="edbar"><span id="cw"></span><span id="cs" class="muted"></span></div></div>
      <div class="cta"><button class="btn btn-solid btn-lg" id="csv" ${ed ? '' : 'disabled'}>Save chapter</button><button class="btn btn-ghost2 btn-lg" id="ccx">Back to chapters</button></div></div></div>`;
    }
    if (ST.imp) {
      const bad = ST.imp.filter((c) => wc(c.body) < MIN || wc(c.body) > MAX).length;
      return `<div class="panel" style="margin-top:0"><h2>${ST.imp.length} chapters found in your file</h2><p class="muted">We cut your file into chapters of ${MIN} to ${MAX.toLocaleString()} words, using your "Chapter" headings when they exist. ${chs.length ? `Your ${chs.length} saved chapter${chs.length === 1 ? '' : 's'} are never touched. Chapters you already have are skipped, and only what comes after your last one is added, even if the file holds the whole book.` : ''}</p>${impTable(ST.imp, 0)}${bad ? `<div class="note bad">${bad} part${bad === 1 ? '' : 's'} are outside ${MIN} to ${MAX.toLocaleString()} words. Fix the file and upload it again.</div>` : ''}
      <div class="cta" style="margin-top:14px">${!bad ? `<button class="btn btn-solid btn-lg" id="ia">${chs.length ? `Continue from chapter ${chs.length + 1}` : 'Add these chapters'}</button>` : ''}<button class="btn btn-ghost2 btn-lg" id="icx">Cancel</button></div></div>`;
    }
    return `<div class="panel" style="margin-top:0"><div class="cta" style="margin-bottom:12px"><button class="btn btn-solid btn-lg" id="cn" ${ed ? '' : 'disabled'}>Write a new chapter</button><button class="btn btn-ghost2 btn-lg" id="cu" ${ed ? '' : 'disabled'}>Upload manuscript (.docx or .txt)</button><input type="file" id="cf" accept=".docx,.txt" hidden></div>
    ${chs.length ? `<div class="chlist">${chs.map((c) => `<a href="#" data-ch="${c.n}"><span style="color:var(--ink);font-size:14px">${c.n}. ${E(c.title || 'Untitled')}</span><span>${(c.words || 0).toLocaleString()} words</span></a>`).join('')}</div>` : '<p class="empty">No chapters yet. Write one here or upload your whole manuscript.</p>'}</div>`;
  }

  const ID_TYPES = ['National ID', 'International Passport', "Driver's Licence", 'Voter Card'];
  const DIALS = ['+234', '+233', '+254', '+27', '+1', '+44', '+971', '+91'];
  const monoText = (m) => m.mono === 'free' ? 'Free: every chapter is free to read.' : m.mono === 'coins' ? `ZUBA: ${m.free_chapters || 0} free chapter${m.free_chapters === 1 ? '' : 's'}, then 20 ZUBA per chapter.` : `Tier: readers pay ${FR.usd(m.tier_naira || 299)} a month to read. ${m.free_chapters || 0} free chapter${m.free_chapters === 1 ? '' : 's'}.`;
  const aiText = { none: 'No, written entirely by me.', assisted: 'AI helped with ideas or editing.', generated: 'Parts were written by AI.' };
  async function submitTab(m, chs, total, ed, s) {
    const kyc = s.kyc, email = (me() || {}).email || '';
    const sp = kyc ? FRWorld.splitDial(kyc.phone) : { dial: '+234', rest: '' }, dial = sp.dial, local = sp.rest;
    const idt = kyc && ID_TYPES.includes(kyc.id_type) ? kyc.id_type : 'National ID';
    const kstat = !kyc ? '<span class="tag2 warn">Not added yet</span>' : kyc.status === 'verified' ? '<span class="tag2 ok">Verified</span>' : kyc.status === 'rejected' ? '<span class="tag2 bad">Needs attention</span>' : '<span class="tag2 info">Waiting for approval</span>';
    const rows = [
      [!!kyc && kyc.status !== 'rejected', 'Author information and ID added', ''],
      [chs.length > 0, 'At least one chapter written', ''],
      [m.is_short || total >= NEED, m.is_short ? 'Short story: no word minimum' : `${NEED.toLocaleString()} words or more (you have ${total.toLocaleString()})`, ''],
      [(m.blurb || '').length >= 20, 'Synopsis added', '<a href="#" data-tab="details">Edit</a>'], [(m.outline || '').length >= 50, 'Plot outline added', '<a href="#" data-tab="details">Edit</a>'], [(m.characters || '').length >= 30, 'Main characters added', '<a href="#" data-tab="details">Edit</a>'],
    ], ready = rows.slice(1).every((r) => r[0]);
    return `<div class="panel" style="margin-top:0"><div class="cthead"><h2>1. Author information ${kstat}</h2></div>
    ${kyc && kyc.status === 'rejected' ? `<div class="note bad"><b>Please fix your details.</b> ${E(kyc.note || 'Check your details and upload a clear ID photo.')}</div>` : ''}
    <p class="muted" style="margin-bottom:12px">Our editors need to know who you are before they can offer you a contract. Your ID is stored privately and only seen by admins.</p>
    <form id="kfs" class="stack" ${ed ? '' : 'inert'}>${field('Legal name', `<input id="sn" maxlength="80" value="${E(kyc ? kyc.legal_name : '')}" placeholder="As shown on your ID" autocomplete="off">`, 'This cannot match a pen name. It must be the name on your ID.')}
    ${field('Email', `<input id="se" value="${E(email)}" readonly>`)}
    <div class="two">${field('Phone number', `<div class="phone">${FRWorld.field('sdl', { mode: 'dial', value: dial })}<input id="sph" inputmode="tel" maxlength="20" value="${E(local)}" placeholder="8012345678"></div>`)}${field('Home address', `<input id="sad" maxlength="300" value="${E(kyc ? kyc.address : '')}" placeholder="Street, city, country">`)}</div>
    <fieldset class="fld"><span>ID type</span><div class="chips">${ID_TYPES.map((t) => `<label class="chip"><input type="radio" name="sidt" value="${E(t)}" ${t === idt ? 'checked' : ''}>${E(t)}</label>`).join('')}</div></fieldset>
    <div class="two">${field('Photo of your ID', '<input id="sim" type="file" accept="image/*">', kyc && kyc.has_image ? 'A photo is on file. Choose a new one only if you want to replace it.' : 'A clear photo of the front of your ID.')}${field('ID number', `<input id="sin" maxlength="60" autocomplete="off" placeholder="${kyc ? 'Only type this to update your ID' : ''}">`, 'Stored privately and encrypted.')}</div></form></div>
    <div class="panel"><h2>2. Book details</h2><dl class="terms"><dt>Title</dt><dd>${E(m.title)}</dd><dt>Genre</dt><dd>${E(m.genre || '')}</dd><dt>Age rating</dt><dd>${E(m.age_rating || '')}</dd><dt>Tags</dt><dd>${E((m.tags || []).join(', ') || 'None')}</dd></dl><p class="muted"><a href="#" data-tab="details">Edit story details</a></p></div>
    <div class="panel"><h2>3. Reader access</h2><p>${E(monoText(m))}</p><p class="muted" style="margin-top:6px">You can ask to change this later. A change on a live story takes effect after 14 days' notice.</p></div>
    <div class="panel"><h2>4. AI disclosure</h2><p>${E(aiText[m.ai_use || 'none'])}</p><p class="muted" style="margin-top:6px">Be honest. This helps editors judge your work fairly. <a href="#" data-tab="details">Change</a></p></div>
    <div class="panel"><h2>Ready to submit?</h2><ul class="check">${rows.map(([ok, t, x]) => `<li class="${ok ? 'ok' : 'no'}">${ok ? '✓' : '○'} ${t} ${x}</li>`).join('')}</ul>
    <p class="muted" style="margin:10px 0 14px">${m.status === 'draft' ? 'Our editors read every submission and reply in the app and by email.' : 'Current status: ' + (STATUS[m.status] || [m.status])[0] + '.'}</p>
    <div class="cta"><button class="btn btn-solid btn-lg" id="sbm" ${ed && ready ? '' : 'disabled'}>${['revisions', 'rejected'].includes(m.status) ? 'Send back to editors' : 'Submit to editors'}</button></div></div>
    <div class="panel"><h2>History</h2>${(s.events || []).filter((e) => e.ms_id === m.id).length ? (s.events || []).filter((e) => e.ms_id === m.id).map((e) => `<div class="rev"><b>${E(e.kind.replace(/_/g, ' '))}</b> <small class="muted">${FR.ago(e.created_at)}</small><p>${E(e.note || '')}</p></div>`).join('') : '<p class="empty">Nothing yet.</p>'}</div>`;
  }

  function bindManuscript(id) {
    const f = $('#msf');
    if (f) {
      $('#mm').onchange = () => { $('#tiere').style.display = $('#mm').value === 'tier' ? 'block' : 'none'; };
      $$('.btn-tag').forEach((b) => (b.onclick = () => { const cur = $('#mtag').value.split(',').map((x) => x.trim()).filter(Boolean); if (!cur.includes(b.dataset.tag) && cur.length < 12) cur.push(b.dataset.tag); $('#mtag').value = cur.join(', '); }));
      let cover = null;
      $('#mcb').onclick = () => $('#mcf').click();
      $('#mcf').onchange = async () => { try { cover = await upload($('#mcf').files[0]); $('#mcv').innerHTML = `<img src="${FR.assetUrl(cover)}" alt="New cover">`; FR.toast('Cover uploaded. Save to keep it.'); } catch (e) { FR.toast(e.message); } };
      let fanOk = !!($('#mfan') && $('#mfan').dataset.had === '1');
      const fanAsk = () => new Promise((res) => {
        const o = document.createElement('div'); o.className = 'gmodal';
        o.innerHTML = `<div class="gm-in fanm"><h2>Fan fiction rules</h2><div class="readbox" id="frb" tabindex="0" style="max-height:52vh;overflow:auto;white-space:pre-wrap">${E(window.FAN_RULES || '')}</div><p class="muted" id="frh">Scroll to the end to accept.</p><div class="gm-act"><button class="btn btn-ghost2" id="frn">No, I don't</button><button class="btn btn-solid" id="fry" disabled>I accept</button></div></div>`;
        document.body.appendChild(o); const rb = o.querySelector('#frb'), y = o.querySelector('#fry');
        const chk = () => { if (rb.scrollTop + rb.clientHeight >= rb.scrollHeight - 20) { y.disabled = false; o.querySelector('#frh').textContent = 'You can accept now.'; } };
        rb.addEventListener('scroll', chk); setTimeout(chk, 200);
        y.onclick = () => { o.remove(); res(true); }; o.querySelector('#frn').onclick = () => { o.remove(); res(false); };
      });
      const mf = $('#mfan'); if (mf) mf.onchange = async () => {
        if (mf.checked && !fanOk) { const ok = await fanAsk(); if (!ok) { mf.checked = false; FR.toast('Fan fiction needs your agreement to the rules, so it cannot be uploaded.'); } else fanOk = true; }
        $('#mfanbox').hidden = !mf.checked;
      };
      f.onsubmit = async (e) => {
        e.preventDefault();
        const g = $('#mg').value, body = { id: id === 'new' ? undefined : id, title: $('#mt').value, genre: g, genreOther: $('#mgo').value, ageRating: ($('input[name=mr]:checked') || {}).value || '16+', warnings: $$('input[name=mw]:checked').map((x) => x.value), blurb: $('#msb').value, tags: $('#mtag').value.split(',').map((x) => x.trim()).filter(Boolean).slice(0, 12), mono: $('#mm').value, free: +$('#mf2').value || 0, tier: Math.round((parseFloat(($('#mti') || {}).value) || 2.99) * 100), cover, isShort: $('#ms').checked, outline: $('#mo').value, characters: $('#mc').value, aiUse: $('#mai').value, fanfiction: $('#mfan').checked, fanUniverse: $('#mfu').value, fanChars: $('#mfc').value, fanAccepted: fanOk };
        if (g === 'Other' && !body.genreOther.trim()) return FR.toast('Type your own genre in the box below the genre list.');
        try { const r = await author('ms-save', body); invalidate(); FR.toast(id === 'new' ? 'Story created. Now add your chapters.' : 'Saved'); if (id === 'new') { ST.tab = 'chapters'; goto('a-write/' + r.id); } else ctx.show(); } catch (er) { FR.toast(er.message); }
      };
      const d = $('#mdel'); if (d) d.onclick = async () => { if (!confirm('Delete this story and all its chapters? This cannot be undone.')) return; try { await author('ms-delete', { id }); invalidate(); FR.toast('Story deleted'); goto('a-write'); } catch (e) { FR.toast(e.message); } };
    }
    $$('[data-tab]').forEach((b) => (b.onclick = (e) => { e.preventDefault(); ST.tab = b.dataset.tab; ST.chapter = null; ST.imp = null; ctx.show(); }));
    const cn = $('#cn'); if (cn) cn.onclick = () => { ST.chapter = 0; ctx.show(); };
    $$('[data-ch]').forEach((a) => (a.onclick = (e) => { e.preventDefault(); ST.chapter = +a.dataset.ch; ctx.show(); }));
    const cu = $('#cu'); if (cu) { cu.onclick = () => $('#cf').click(); $('#cf').onchange = async () => { try { FR.toast('Reading your file…'); const t = await fileText($('#cf').files[0]); const chs = split(t); if (!chs.length) throw new Error('No text was found in that file.'); ST.imp = chs; ctx.show(); } catch (e) { FR.toast(e.message); } }; }
    const cb = $('#cb'); if (cb) {
      const upd = () => { const w = wc(cb.value), ok = w >= MIN && w <= MAX; $('#cw').innerHTML = `<b>${w.toLocaleString()}</b> words · <span class="${ok ? 'okc' : 'badc'}">${w < MIN ? `${MIN - w} more to reach ${MIN}` : w > MAX ? `${w - MAX} over the ${MAX.toLocaleString()} limit` : 'Length is good'}</span>`; };
      upd(); let t; cb.oninput = () => { upd(); clearTimeout(t); t = setTimeout(() => { if (ST.chapter === 0) { try { localStorage.setItem('fr_draft_' + id, JSON.stringify({ title: $('#ct').value, body: cb.value })); $('#cs').textContent = 'Draft kept on this device'; } catch {} } }, 800); };
      $('#ccx').onclick = () => { ST.chapter = null; ctx.show(); };
      $('#csv').onclick = async () => { const w = wc(cb.value); if (w < MIN || w > MAX) return FR.toast(`A chapter must be ${MIN} to ${MAX.toLocaleString()} words. This one has ${w.toLocaleString()}.`); try { await author('ms-chapter', { id, n: ST.chapter || undefined, title: $('#ct').value, body: cb.value }); try { localStorage.removeItem('fr_draft_' + id); } catch {} invalidate(); FR.toast('Chapter saved'); ST.chapter = null; ctx.show(); } catch (e) { FR.toast(e.message); } };
    }
    const ia = $('#ia'), icx = $('#icx');
    if (ia) ia.onclick = async () => { try { const r = await author('ms-import', { id, chapters: ST.imp }); invalidate(); FR.toast(`${r.added} new chapter${r.added === 1 ? '' : 's'} added.${r.note || ''}`); ST.imp = null; ctx.show(); } catch (e) { FR.toast(e.message); } };
    if (icx) icx.onclick = () => { ST.imp = null; ctx.show(); };
    const sb = $('#sbm'); if (sb) sb.onclick = async () => {
      try {
        const k = AS && AS.kyc, f = $('#sim') && $('#sim').files[0], num = ($('#sin') || {}).value || '';
        const body = { legalName: $('#sn').value.trim(), phone: `${$('#sdl').value} ${$('#sph').value.trim()}`, address: $('#sad').value.trim(), idType: ($('input[name=sidt]:checked') || {}).value || 'National ID', idNumber: num.trim() };
        const touched = !k || f || num.trim() || body.legalName !== k.legal_name || body.phone !== k.phone || body.address !== k.address || body.idType !== k.id_type;
        if (touched) {
          if (body.legalName.length < 3) return FR.toast('Enter your legal name as it appears on your ID.');
          if ($('#sph').value.replace(/\D/g, '').length < 6) return FR.toast('Enter your phone number.');
          if (body.address.length < 8) return FR.toast('Enter your home address.');
          if (!k && !f) return FR.toast('Add a photo of your ID.');
          if (body.idNumber.length < 5) return FR.toast(k ? 'Type your ID number again to save your changes.' : 'Enter your ID number.');
        }
        if (!confirm('Send this story to our editors now? You will not be able to change it while they review it.')) return;
        if (touched) { if (f) { body.idImage = await fileB64(f, 1100000); body.mime = 'image/jpeg'; } await author('kyc', body); }
        await author('ms-submit', { id }); invalidate(); FR.toast('Submitted. We will tell you when there is a decision.'); ctx.show();
      } catch (e) { invalidate(); FR.toast(e.message); }
    };
  }

  /* ---------- a published story: edit details, add chapters ---------- */
  async function liveBook(bid) {
    const b = byId(bid); if (!b || b.author_id !== me().id) return `<p class="empty">That story was not found. <a href="#a-write">Back to Author Studio</a></p>`;
    let det = { chapters: [] }; try { det = await A('book', { bookId: bid }); } catch {}
    const chs = det.chapters || [], done = b.status === 'Completed', MN = { free: 'Free', coins: 'ZUBA (pay per chapter)', tier: 'Tier (monthly subscription)' }, pend = ((ctx.D && ctx.D().requests) || []).find((r) => r.book_id === bid);
    if (ST.live && ST.live.mode === 'write') {
      let c = { title: '', body: '' }; const n = ST.live.n || b.chapters + 1;
      if (ST.live.n) { try { const r = await A('read', { bookId: bid, chapter: ST.live.n }); c = { title: r.title || '', body: r.body || r.text || '' }; } catch {} }
      return `<p class="crumb"><a href="#a-write">Author Studio</a> / <a href="#a-write/book:${E(bid)}">${E(b.title)}</a></p><h1>${ST.live.n ? 'Edit chapter ' + n : 'New chapter ' + n}</h1><div class="stack">${field('Chapter title', `<input id="ct" maxlength="120" value="${E(c.title)}" placeholder="Optional">`)}<div class="ed"><textarea id="cb" placeholder="Write your chapter here.">${E(c.body)}</textarea><div class="edbar"><span id="cw"></span><span id="cs" class="muted"></span></div></div><div class="cta"><button class="btn btn-solid btn-lg" id="lsv">${ST.live.n ? 'Save changes' : 'Publish chapter'}</button><button class="btn btn-ghost2 btn-lg" id="lcx">Cancel</button></div></div>`;
    }
    if (ST.live && ST.live.mode === 'import') {
      const bad = ST.live.chs.filter((c) => wc(c.body) < MIN || wc(c.body) > MAX).length;
      return `<p class="crumb"><a href="#a-write">Author Studio</a> / <a href="#a-write/book:${E(bid)}">${E(b.title)}</a></p><h1>${ST.live.chs.length} chapters found</h1><p class="lede">Your ${b.chapters} live chapters are never touched. Chapters you already have are skipped, and only what comes after chapter ${b.chapters} goes live, even if the file holds the whole book.</p>${impTable(ST.live.chs, 0)}${bad ? `<div class="note bad">${bad} part${bad === 1 ? '' : 's'} are outside ${MIN} to ${MAX.toLocaleString()} words. Fix the file and upload it again.</div>` : ''}<div class="cta" style="margin-top:14px">${!bad ? '<button class="btn btn-solid btn-lg" id="lim">Add these chapters</button>' : ''}<button class="btn btn-ghost2 btn-lg" id="lcx">Cancel</button></div>${ST.live.chs.length > 25 ? '<div class="note bad">You can add up to 25 chapters at a time.</div>' : ''}`;
    }
    return `<p class="crumb"><a href="#a-write">Author Studio</a> / ${E(b.title)}</p><h1>${E(b.title)} <span class="tag2 ok">${E(b.status)}</span></h1><p class="lede">${b.chapters} chapters. New chapters go live straight away and followers are notified.</p>
    <div class="panel" style="margin-top:0"><h2>Add chapters</h2>${done ? '<p class="muted">This story is marked complete, so no more chapters can be added.</p>' : '<div class="cta"><button class="btn btn-solid btn-lg" id="lw">Write the next chapter</button><button class="btn btn-ghost2 btn-lg" id="lu">Upload chapters (.docx or .txt)</button><input type="file" id="lf" accept=".docx,.txt" hidden></div>'}
    ${chs.length ? `<div class="chlist" style="margin-top:14px">${chs.map((c) => `<a href="#" data-lch="${c.n}"><span style="color:var(--ink);font-size:14px">${c.n}. ${E(c.title || 'Untitled')}</span><span>${b.mono === 'free' || c.n <= b.free_chapters ? 'Free' : b.mono === 'coins' ? (b.coin_price || 20) + ' ZUBA' : 'Tier'} · Edit</span></a>`).join('')}</div>` : ''}</div>
    <div class="panel"><h2>Monetisation</h2><p>Currently <b>${E(MN[b.mono] || b.mono)}</b>${b.mono === 'tier' ? ` at ${FR.usd(b.tier_naira || 0)} a month` : b.mono === 'coins' ? ` at ${b.coin_price || 20} ZUBA a chapter after ${b.free_chapters || 0} free` : ''}.</p><div class="note"><b>This story is live, so access rules are protected.</b> A change takes effect after 14 days' notice, and readers who already unlocked chapters or subscribed keep their access.</div>${pend ? `<div class="note ok"><b>Switching to ${E(MN[pend.to_mono])} on ${new Date(pend.effective).toLocaleDateString()}.</b> Readers have been told.</div>` : `<div class="cta">${['free', 'coins', 'tier'].filter((x) => x !== b.mono).map((x) => `<button class="btn btn-ghost2" data-mono="${x}">Switch to ${E(MN[x])}</button>`).join('')}</div>`}</div>
    <div class="panel"><h2>Story details</h2><form id="lf2" class="stack">${field('Title', `<input id="lt" maxlength="120" value="${E(b.title)}">`)}${field('Synopsis', `<textarea id="lb" rows="5" maxlength="2000">${E(b.blurb || '')}</textarea>`)}
    ${field('Status', sel('ls', [['Ongoing', 'Ongoing'], ['Completed', 'Completed (no more chapters)']], b.status), 'A completed story cannot be reopened.')}
    <fieldset class="fld"><span>Cover</span><div class="coverrow"><div class="cov" id="lcv">${FR.cover(b)}</div><div><input type="file" id="lcf" accept="image/*" hidden><button type="button" class="btn btn-ghost2" id="lcb">Change cover</button></div></div></fieldset><div class="cta"><button class="btn btn-solid btn-lg" type="submit">Save changes</button></div></form></div>`;
  }
  function bindLive(bid) {
    const b = byId(bid); if (!b) return;
    const back = () => { ST.live = null; ctx.show(); };
    const lw = $('#lw'); if (lw) lw.onclick = () => { ST.live = { mode: 'write' }; ctx.show(); };
    $$('[data-lch]').forEach((a) => (a.onclick = (e) => { e.preventDefault(); ST.live = { mode: 'write', n: +a.dataset.lch }; ctx.show(); }));
    const lu = $('#lu'); if (lu) { lu.onclick = () => $('#lf').click(); $('#lf').onchange = async () => { try { FR.toast('Reading your file…'); const chs = split(await fileText($('#lf').files[0])); if (!chs.length) throw new Error('No text was found in that file.'); ST.live = { mode: 'import', chs }; ctx.show(); } catch (e) { FR.toast(e.message); } }; }
    const cb = $('#cb'); if (cb) {
      const upd = () => { const w = wc(cb.value), ok = w >= MIN && w <= MAX; $('#cw').innerHTML = `<b>${w.toLocaleString()}</b> words · <span class="${ok ? 'okc' : 'badc'}">${w < MIN ? `${MIN - w} more to reach ${MIN}` : w > MAX ? `${w - MAX} over the ${MAX.toLocaleString()} limit` : 'Length is good'}</span>`; };
      upd(); cb.oninput = upd; $('#lcx').onclick = back;
      $('#lsv').onclick = async () => { const w = wc(cb.value); if (w < MIN || w > MAX) return FR.toast(`A chapter must be ${MIN} to ${MAX.toLocaleString()} words. This one has ${w.toLocaleString()}.`); try { await A('chapter', { bookId: bid, n: ST.live.n || undefined, title: $('#ct').value, body: cb.value }); FR.toast('Chapter saved'); ST.live = null; await refresh(); } catch (e) { FR.toast(e.message); } };
    }
    const li = $('#lim'); if (li) { $('#lcx').onclick = back; li.onclick = async () => { try { const r = await A('append-chapters', { bookId: bid, chapters: ST.live.chs, expect: b.chapters }); FR.toast(`${r.added} new chapter${r.added === 1 ? '' : 's'} added.${r.note || ''}`); ST.live = null; await refresh(); } catch (e) { FR.toast(e.message); } }; }
    else { const lc = $('#lcx'); if (lc) lc.onclick = back; }
    $$('[data-mono]').forEach((x) => (x.onclick = async () => { if (!confirm('Switch this story to ' + x.dataset.mono + '? Readers are told today and the change takes effect in 14 days. Anything they already unlocked stays theirs.')) return; try { await A('mono-request', { bookId: bid, to: x.dataset.mono }); FR.toast('Change scheduled in 14 days'); await refresh(); } catch (e) { FR.toast(e.message); } }));
    const f = $('#lf2'); if (f) {
      let cover = null; $('#lcb').onclick = () => $('#lcf').click();
      $('#lcf').onchange = async () => { try { cover = await upload($('#lcf').files[0]); $('#lcv').innerHTML = `<img src="${FR.assetUrl(cover)}" alt="New cover">`; FR.toast('Cover uploaded. Save to keep it.'); } catch (e) { FR.toast(e.message); } };
      f.onsubmit = async (e) => { e.preventDefault(); try { await A('book-edit', { bookId: bid, title: $('#lt').value, blurb: $('#lb').value, status: $('#ls').value, cover }); FR.toast('Saved'); await refresh(); } catch (er) { FR.toast(er.message); } };
    }
  }

  /* ---------- author details, payouts, contracts ---------- */
  async function details() {
    const s = await state(true), k = s.kyc, m = s.method, e = s.earnings || {};
    const st = !k ? '<div class="note warn"><b>Not added yet.</b> We need these details to verify you and pay you. They are private.</div>' : k.status === 'verified' ? '<div class="note ok"><b>Verified.</b> You can withdraw your earnings.</div>' : k.status === 'rejected' ? `<div class="note bad"><b>Needs attention.</b> ${E(k.note || 'Please check your details and upload a clear ID photo.')}</div>` : '<div class="note"><b>Waiting for approval.</b> We will notify you when it is done.</div>';
    return `<h1>Author details & payouts</h1><p class="lede">Verify who you are once, add where to send your money, then withdraw whenever your balance allows.</p>${st}
    <div class="panel" style="margin-top:0"><h2>Your details</h2><form id="kf" class="stack">${field('Legal name', `<input id="kn" maxlength="80" value="${E(k ? k.legal_name : '')}" placeholder="As shown on your ID">`)}<div class="two">${field('Phone', `<input id="kp" maxlength="30" value="${E(k ? k.phone : '')}" inputmode="tel">`)}${field('ID type', sel('kt', [['National ID', 'National ID'], ['Passport', 'Passport'], ["Driver's licence", "Driver's licence"], ['Voter card', 'Voter card'], ['Other', 'Other']], k ? k.id_type : 'National ID'))}</div>${field('Home address', `<textarea id="ka" rows="2" maxlength="300">${E(k ? k.address : '')}</textarea>`)}${field('ID number', `<input id="ki" maxlength="60" placeholder="${k ? 'Enter again to update' : ''}" autocomplete="off">`)}
    ${field('Photo of your ID', '<input id="kimg" type="file" accept="image/*">', k && k.has_image ? 'A photo is on file. Choose a new one to replace it.' : 'A clear photo of the front of your government ID.')}<div class="cta"><button class="btn btn-solid btn-lg" type="submit">Save details</button></div></form></div>
    <div class="panel"><h2>Payout method</h2>${m ? `<p class="muted">Current: <b>${E(m.kind)}</b> · ${E(m.holder)} · ${E(m.hint)}</p>` : '<p class="muted">Add where we should send your money. The account name must match your legal name.</p><div class="note warn"><b>Use a local payment method.</b> Please choose a bank account or mobile money from your own country. If you live in Nigeria, use a Nigerian bank account or mobile money, not Payoneer or PayPal. PayPal and Payoneer are only for authors who cannot receive local payments.</div>'}
    <form id="pf" class="stack">${field('Method', sel('pk', [['bank', 'Bank transfer'], ['paypal', 'PayPal'], ['payoneer', 'Payoneer']], m ? m.kind : 'bank'))}${field('Account holder name', `<input id="ph" maxlength="80" value="${E(m ? m.holder : '')}">`)}<div id="pbank" class="two">${field('Bank name', '<input id="pb" maxlength="60">')}${field('Account number', '<input id="pn" maxlength="20" inputmode="numeric">')}</div><div id="pmail" style="display:none">${field('Email linked to the account', '<input id="pe" type="email" maxlength="120">')}</div><div class="cta"><button class="btn btn-solid btn-lg" type="submit">Save payout method</button></div></form></div>
    <div class="panel"><h2>Withdraw</h2><div class="cards" style="margin-bottom:12px"><div class="card dark"><div class="k">Available</div><div class="v">${FR.usd(e.available || 0)}</div></div><div class="card"><div class="k">Pending</div><div class="v">${FR.usd(e.pending || 0)}</div></div></div>${field('Amount (USD)', `<input id="wa" type="number" step="0.01" min="0" placeholder="${((e.minWithdraw || 0) / 100).toFixed(2)} minimum">`, `Minimum ${FR.usd(e.minWithdraw || 0)}. Payments are made between day 1 and day 30 after you ask.`)}<div class="cta"><button class="btn btn-solid btn-lg" id="wb">Request withdrawal</button></div></div>`;
  }
  function bindDetails() {
    const pk = $('#pk'), toggle = () => { $('#pbank').style.display = pk.value === 'bank' ? '' : 'none'; $('#pmail').style.display = pk.value === 'bank' ? 'none' : 'block'; }; pk.onchange = toggle; toggle();
    $('#kf').onsubmit = async (e) => { e.preventDefault(); try { const f = $('#kimg').files[0], body = { legalName: $('#kn').value, phone: $('#kp').value, address: $('#ka').value, idType: $('#kt').value, idNumber: $('#ki').value }; if (f) { body.idImage = await fileB64(f, 1100000); body.mime = 'image/jpeg'; } await author('kyc', body); invalidate(); FR.toast('Saved. We will review your details.'); ctx.show(); } catch (er) { FR.toast(er.message); } };
    $('#pf').onsubmit = async (e) => { e.preventDefault(); try { await author('method', { kind: pk.value, holder: $('#ph').value, bank: $('#pb').value, number: $('#pn').value, email: $('#pe').value }); invalidate(); FR.toast('Payout method saved'); ctx.show(); } catch (er) { FR.toast(er.message); } };
    $('#wb').onclick = async () => { const cents = Math.round(parseFloat($('#wa').value) * 100); if (!cents || cents <= 0) return FR.toast('Enter an amount.'); if (!confirm('Request a withdrawal of ' + FR.usd(cents) + '?')) return; try { await author('withdraw', { amount: cents }); invalidate(); FR.toast('Withdrawal requested'); ctx.show(); } catch (er) { FR.toast(er.message); } };
  }
  async function contracts() {
    const s = await state(true), list = s.contracts || [];
    const lab = { offered: 'Waiting for your answer', offer_accepted: 'Offer accepted', negotiating: 'Changes requested', accepted: 'Signed', declined: 'Declined', expired: 'Expired', renewed: 'Renewed', lapsed: 'Deadline passed', terminated: 'Ended', withdrawn: 'Withdrawn' };
    const kindTxt = (c) => ({ free: 'Free: readers read every chapter free', coins: `ZUBA: ${c.free_chapters ?? 3} free chapters, then ZUBA per chapter`, tier: `Tier: ${FR.usd(c.tier_cents || 0)} per month` }[c.kind] || c.kind);
    const card = (c) => {
      const offer = c.phase === 'offer', open = c.status === 'offered', t = c.terms_j && typeof c.terms_j === 'object' ? c.terms_j : {}, rows = Object.entries(t).filter(([, v]) => v && typeof v !== 'object' && String(v).trim());
      const chip = `<span class="tag2 ${c.status === 'accepted' || c.status === 'offer_accepted' ? 'ok' : open ? 'warn' : ''}">${E(offer && open ? 'Offer: waiting for you' : lab[c.status] || c.status)}</span>`;
      let body = '';
      if (offer) {
        body += `<div class="note"><b>This is an offer, not the contract.</b> If you accept, our editors are told and will send you the full contract here. You read it and sign it before anything is binding.</div>`;
        body += `<h3 class="sub">Offer summary</h3><div class="readbox short">${E(c.terms || '')}</div>`;
        if (c.status === 'offer_accepted') body += `<div class="note ok"><b>You accepted this offer.</b> Watch this page. The full contract will appear here for you to read and sign.</div>`;
        if (open) body += `<div class="cta" style="margin-top:12px"><button class="btn btn-solid" data-acc="${c.id}">Accept offer</button><button class="btn btn-ghost2" data-dec="${c.id}">Decline</button></div>`;
      } else {
        if (rows.length) body += `<dl class="terms">${rows.map(([k, v]) => `<dt>${E(k.replace(/([A-Z])/g, ' $1').toLowerCase())}</dt><dd>${E(v)}</dd>`).join('')}</dl>`;
        body += `<h3 class="sub">${open ? 'Read the full contract before you sign' : 'The contract'}</h3><div style="margin:0 0 8px;display:flex;gap:8px;flex-wrap:wrap"><button class="btn btn-ghost2 sm" data-pdf="${c.id}">Open full screen</button><button class="btn btn-ghost2 sm" data-dl="${c.id}">Download PDF</button></div><iframe class="docframe" id="rb${c.id}" data-doc="${c.id}" title="Contract" style="width:100%;height:72vh;border:1px solid var(--line);border-radius:14px;background:#eee"></iframe>`;
        if (open) body += `<div class="signbox"><p class="muted" id="rh${c.id}">Scroll to the end of the contract to unlock signing.</p><label class="rad one"><input type="checkbox" id="rc${c.id}" disabled><b>I have read this whole contract and I agree to it.</b></label>${field('Type your full legal name to sign', `<input id="rn${c.id}" maxlength="120" placeholder="Your legal name" autocomplete="off" disabled>`, 'Use the same name as on your author details. This is your electronic signature.')}<div class="sigwrap"><div class="sigtop"><b>Choose how to sign</b><button type="button" class="btn btn-ghost2 sm" data-sigclr="${c.id}">Clear</button></div><div class="sigmodes" style="display:flex;gap:8px;margin:8px 0;flex-wrap:wrap"><button type="button" class="btn btn-solid sm" data-sm="type" data-sid="${c.id}">Type my name</button><button type="button" class="btn btn-ghost2 sm" data-sm="draw" data-sid="${c.id}">Draw on screen</button><button type="button" class="btn btn-ghost2 sm" data-sm="upload" data-sid="${c.id}">Upload my signature</button></div><p class="muted" id="sgh${c.id}" style="margin:0 0 8px">Your typed name above becomes your signature.</p><input type="file" accept="image/*" id="sgf${c.id}" style="display:none;margin-bottom:8px"><canvas class="sigpad" id="sg${c.id}" width="560" height="170"></canvas></div><div class="cta"><button class="btn btn-solid btn-lg" data-sign="${c.id}" disabled>Sign contract</button><button class="btn btn-ghost2" data-dec="${c.id}">Decline</button></div></div>`;
        if (c.status === 'accepted') body += `<div class="note ok"><b>Signed${c.signed_name ? ' by ' + E(c.signed_name) : ''}${c.signed_at ? ' on ' + E(new Date(c.signed_at).toLocaleDateString()) : ''}.</b>${c.expires_at ? ' Runs until ' + E(String(c.expires_at).slice(0, 10)) + '.' : ''} <button class="btn btn-ghost2 sm" data-dl="${c.id}" style="margin-left:8px">Download PDF</button></div>`;
      }
      if (c.status === 'negotiating') body += `<div class="note"><b>Your request:</b> ${E(c.negotiation || '')}<br>The editors are reviewing it and will send an updated version.</div>`;
      if (open && c.deadline) body += `<p class="muted" style="margin-top:8px">Please answer by ${E(new Date(c.deadline).toLocaleDateString())}.</p>`;
      return `<div class="panel ctcard" data-c="${c.id}"><div class="cthead"><div><h2 style="margin-bottom:4px">${E(c.title)}</h2><p class="muted">${E(c.number || '')} · ${E(kindTxt(c))}${c.version > 1 ? ' · version ' + c.version : ''}</p></div>${chip}</div>${body}</div>`;
    };
    return `<h1>Contracts</h1><p class="lede">First you get a short offer to accept or decline. If you accept, our editors send the full contract. You read it all and sign it with your name.</p>${list.length ? list.map(card).join('') : '<div class="panel"><p class="empty">No offers yet. When our editors love your story they will send an offer here, and you will be notified.</p></div>'}`;
  }
  const wirePrint = (w) => { try { const b = w.document.querySelector('.bar button'); if (b) b.onclick = () => w.print(); } catch {} };
  const getPdf = async (id) => { const r = await author('contract-pdf', { id }); const bin = atob(r.pdf), u8 = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u8[i] = bin.charCodeAt(i); const url = URL.createObjectURL(new Blob([u8], { type: 'application/pdf' })); const a = document.createElement('a'); a.href = url; a.download = r.name; document.body.appendChild(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(url), 5000); };
  function bindContracts() {
    $$('iframe[data-doc]').forEach(async (f) => { try { const r = await author('contract-html', { id: +f.dataset.doc }); f.srcdoc = r.html; } catch (e) { f.srcdoc = '<p style="font:14px sans-serif;padding:20px">Could not load the contract. Refresh the page.</p>'; } });
    const run = (body, ok) => async () => { try { await author('contract', body); invalidate(); FR.toast(ok); ctx.show(); } catch (e) { FR.toast(e.message); } };
    $$('[data-acc]').forEach((x) => (x.onclick = () => confirm('Accept this offer? Our editors will then send you the full contract to read and sign.') && run({ id: +x.dataset.acc, accept: true }, 'Offer accepted. The full contract is coming.')()));
    $$('[data-dec]').forEach((x) => (x.onclick = () => confirm('Decline? The editors will be told.') && run({ id: +x.dataset.dec, accept: false }, 'Declined')()));
    $$('[data-sign]').forEach((x) => { const id = x.dataset.sign, rb = $('#rb' + id), cb = $('#rc' + id), nm = $('#rn' + id), hint = $('#rh' + id);
      const unlock = () => { cb.disabled = false; nm.disabled = false; hint.textContent = 'You can sign now.'; };
      const check = () => { try { const w = rb.contentWindow, d = rb.contentDocument; if (w.scrollY + w.innerHeight >= d.documentElement.scrollHeight - 60) unlock(); } catch { unlock(); } };
      rb.addEventListener('load', () => { wirePrint(rb.contentWindow); try { rb.contentWindow.addEventListener('scroll', check); } catch { unlock(); } setTimeout(check, 300); });
      const cv = $('#sg' + id), g = cv.getContext('2d'); let drawing = false, inked = false, mode = 'type';
      g.lineWidth = 3; g.lineCap = 'round'; g.strokeStyle = '#1A1A2E';
      const pt = (e) => { const r = cv.getBoundingClientRect(), t = e.touches ? e.touches[0] : e; return [(t.clientX - r.left) * cv.width / r.width, (t.clientY - r.top) * cv.height / r.height]; };
      const down = (e) => { if (mode !== 'draw') return; e.preventDefault(); drawing = true; const [px, py] = pt(e); g.beginPath(); g.moveTo(px, py); g.lineTo(px + 0.1, py + 0.1); g.stroke(); inked = true; ready(); };
      const move = (e) => { if (!drawing || mode !== 'draw') return; e.preventDefault(); const [px, py] = pt(e); g.lineTo(px, py); g.stroke(); };
      const up = () => { drawing = false; };
      cv.addEventListener('mousedown', down); cv.addEventListener('mousemove', move); window.addEventListener('mouseup', up);
      cv.addEventListener('touchstart', down, { passive: false }); cv.addEventListener('touchmove', move, { passive: false }); cv.addEventListener('touchend', up);
      const clr = $(`[data-sigclr="${id}"]`); if (clr) clr.onclick = () => { g.clearRect(0, 0, cv.width, cv.height); inked = false; const f = $('#sgf' + id); if (f) f.value = ''; ready(); };
      const hints = { type: 'Your typed name above becomes your signature.', draw: 'Draw your signature in the box with your mouse or finger.', upload: 'Choose a clear photo or scan of your signature (PNG or JPG).' };
      const setMode = (m) => { mode = m; g.clearRect(0, 0, cv.width, cv.height); inked = false; $$(`[data-sid="${id}"]`).forEach((b) => { b.className = 'btn sm ' + (b.dataset.sm === m ? 'btn-solid' : 'btn-ghost2'); }); $('#sgh' + id).textContent = hints[m]; const f = $('#sgf' + id); f.value = ''; f.style.display = m === 'upload' ? 'block' : 'none'; cv.style.opacity = m === 'type' ? 0.45 : 1; if (m === 'type') paintType(); ready(); };
      const paintType = () => { g.clearRect(0, 0, cv.width, cv.height); const t = nm.value.trim(); if (!t) return; g.save(); g.fillStyle = '#1A1A2E'; let sz = 64; g.font = `italic ${sz}px "Segoe Script","Brush Script MT","Snell Roundhand",cursive`; while (g.measureText(t).width > cv.width - 40 && sz > 18) { sz -= 4; g.font = `italic ${sz}px "Segoe Script","Brush Script MT","Snell Roundhand",cursive`; } g.textBaseline = 'middle'; g.fillText(t, 20, cv.height / 2); g.restore(); };
      $$(`[data-sid="${id}"]`).forEach((b) => (b.onclick = () => setMode(b.dataset.sm)));
      $('#sgf' + id).onchange = (ev) => { const f = ev.target.files[0]; if (!f) return; if (!/^image\//.test(f.type)) { FR.toast('Choose an image file'); ev.target.value = ''; return; } const im = new Image(), u = URL.createObjectURL(f); im.onload = () => { g.clearRect(0, 0, cv.width, cv.height); const k = Math.min(cv.width / im.width, cv.height / im.height, 1); const w = im.width * k, h = im.height * k; g.fillStyle = '#fff'; g.fillRect(0, 0, cv.width, cv.height); g.drawImage(im, (cv.width - w) / 2, (cv.height - h) / 2, w, h); inked = true; URL.revokeObjectURL(u); ready(); }; im.onerror = () => { FR.toast('That image could not be read'); URL.revokeObjectURL(u); }; im.src = u; };
      const ready = () => (x.disabled = !(cb.checked && nm.value.trim().length >= 3 && (mode === 'type' || inked))); cb.onchange = ready; nm.oninput = () => { if (mode === 'type') paintType(); ready(); }; setTimeout(() => setMode('type'), 0);
      x.onclick = () => { if (!confirm('Sign this contract? This is legally binding.')) return; if (mode === 'type') paintType(); const out = document.createElement('canvas'); out.width = cv.width; out.height = cv.height; const o = out.getContext('2d'); o.fillStyle = '#fff'; o.fillRect(0, 0, out.width, out.height); o.drawImage(cv, 0, 0); run({ id: +id, accept: true, name: nm.value.trim(), read: true, signature: out.toDataURL('image/png') }, 'Contract signed. Congratulations!')(); };
    });
    $$('[data-dl]').forEach((x) => (x.onclick = async () => { x.disabled = true; try { await getPdf(+x.dataset.dl); } catch (e) { FR.toast(e.message || 'Could not make the PDF'); } x.disabled = false; }));
    $$('[data-pdf]').forEach((x) => (x.onclick = async () => { const w = window.open('', '_blank'); if (!w) return FR.toast('Allow pop-ups to open the PDF'); try { const r = await author('contract-html', { id: +x.dataset.pdf }); w.document.open(); w.document.write(r.html); w.document.close(); wirePrint(w); } catch (e) { w.close(); FR.toast(e.message || 'Could not open the contract'); } }));
  }

  return {
    invalidate, fileB64,
    view: async (sub) => (!sub ? ((ST = { tab: 'details', chapter: null, imp: null, live: null }), overview()) : sub.startsWith('book:') ? liveBook(sub.slice(5)) : manuscript(sub)),
    bind: (route, sub) => { if (route === 'a-write') { if (sub && sub.startsWith('book:')) bindLive(sub.slice(5)); else if (sub) bindManuscript(sub); } if (route === 'a-details') bindDetails(); if (route === 'a-contracts') bindContracts(); },
    details, contracts,
  };
};
