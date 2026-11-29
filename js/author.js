/* Public author page: bio, followers, stories and recent posts. */
(async () => {
  const name = new URLSearchParams(location.search).get('name') || '', main = document.getElementById('main'), E = FR.esc;
  if (!name) { main.innerHTML = '<p class="empty">Author not found.</p>'; return; }
  const si = FR.signedIn();
  let cat; try { cat = await FR.catalog(); } catch (e) { main.innerHTML = `<p class="empty">${E(e.message)}</p>`; return; }
  const books = (cat.books || []).filter((b) => b.author === name), person = (cat.people || []).find((p) => p.name === name) || {};
  if (!books.length && !person.name) { main.innerHTML = '<p class="empty">We could not find that author. <a href="/" style="color:var(--rose);font-weight:600">Back to home</a></p>'; return; }
  document.title = name + ' | Stories by ' + name + ' on Fictiva Read';
  if (si) { await FRM.load(); }
  let people = { followers: [], following: [] }; try { people = await FR.api('connections', { name }, { auth: si }); } catch {}
  const posts = (cat.posts || []).filter((p) => p.author === name).slice(0, 6), fc = (cat.followers || []).find((x) => x.author === name);
  const reads = books.reduce((a, b) => a + (b.reads || 0), 0), isMe = si && FRM.me() && FRM.me().name === name;
  const avatar = person.avatar && /^a[0-9a-f]{18}$/.test(person.avatar) ? `<img src="${FR.assetUrl(person.avatar)}" alt="">` : E(name[0].toUpperCase());
  const list = (rows, empty) => rows.length ? `<div class="people">${rows.map((p) => `<a href="/author/?name=${encodeURIComponent(p.name)}"><span class="avatar sm">${p.avatar && /^a[0-9a-f]{18}$/.test(p.avatar) ? `<img src="${FR.assetUrl(p.avatar)}" alt="">` : E((p.name || '?')[0].toUpperCase())}</span><span><b>${E(p.name)}</b><small>${E(p.bio || 'Reader on Fictiva Read.')}</small></span></a>`).join('')}</div>` : `<p class="empty">${empty}</p>`;
  const draw = () => {
    const fol = si && FRM.following(name), followers = fc ? fc.n : people.followers.length;
    main.innerHTML = `<p class="crumb"><a href="/">Home</a> / Authors</p><section class="ap"><div class="me big"><div class="avatar lg">${avatar}</div><div><h1>${E(name)}</h1><p class="muted">${E(person.bio || 'Writes on Fictiva Read.')}</p></div></div>
    <div class="cards" style="margin:14px 0"><div class="card"><div class="k">Stories</div><div class="v">${books.length}</div></div><div class="card"><div class="k">Reads</div><div class="v">${FR.compact(reads)}</div></div><a class="card" href="#fol" id="tf"><div class="k">Followers</div><div class="v">${FR.compact(followers)}</div></a><a class="card" href="#fol" id="tg"><div class="k">Following</div><div class="v">${people.following.length}</div></a></div>
    ${isMe ? '<div class="cta"><a class="btn btn-solid" href="/me/#a-write">Open Author Studio</a></div>' : `<div class="cta"><button class="btn ${fol ? 'btn-ghost2' : 'btn-solid'} btn-lg" id="fb">${fol ? 'Following' : 'Follow'}</button><button class="btn btn-ghost2" id="sh">Share</button></div>`}</section>
    <section class="panel"><h2>Stories</h2>${books.length ? `<div class="shelf">${books.map((b) => `<a href="/book/?id=${encodeURIComponent(b.id)}"><div class="cov">${FR.cover(b)}</div><h3>${E(b.title)}</h3><span class="badge">${FR.compact(b.reads || 0)} reads</span></a>`).join('')}</div>` : '<p class="empty">Nothing published yet.</p>'}</section>
    ${posts.length ? `<section class="panel"><h2>Recent posts</h2>${posts.map((p) => `<div class="rev"><p>${E(p.body)}</p><small class="muted">${FR.ago(p.created_at)} · ${p.likes || 0} likes</small></div>`).join('')}</section>` : ''}
    <section class="panel" id="fol"><div class="tabs"><button class="on" data-pt="f">Followers (${people.followers.length})</button><button data-pt="g">Following (${people.following.length})</button></div><div id="pl">${list(people.followers, 'When people follow ' + E(name) + ', they will show up here.')}</div></section>`;
    document.querySelectorAll('[data-pt]').forEach((b) => (b.onclick = () => { document.querySelectorAll('[data-pt]').forEach((x) => x.classList.toggle('on', x === b)); document.getElementById('pl').innerHTML = b.dataset.pt === 'f' ? list(people.followers, 'When people follow ' + E(name) + ', they will show up here.') : list(people.following, E(name) + ' is not following anyone yet.'); }));
    const fb = document.getElementById('fb'); if (fb) fb.onclick = async () => { if (!si) return FRM.needLogin(); if (await FRM.run('follow', { author: name }, fol ? 'Unfollowed' : 'Following ' + name)) { try { people = await FR.api('connections', { name }, { auth: true }); } catch {} draw(); } };
    const sh = document.getElementById('sh'); if (sh) sh.onclick = () => FRM.share(name + ' on Fictiva Read');
  };
  draw();
})();
