/* Blog page behaviour: copy link, comments. Articles themselves are server-rendered for search engines. */
(() => {
  const E = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const ac = document.getElementById('adClose'); if (ac) ac.onclick = () => { const a = document.getElementById('adAnchor'); if (a) a.remove(); };
  const copy = document.getElementById('copylink');
  if (copy) copy.onclick = async () => { try { await navigator.clipboard.writeText(copy.dataset.url); FR.toast('Link copied'); } catch { FR.toast(copy.dataset.url); } };
  try { document.querySelectorAll('ins.adsbygoogle').forEach(() => { (window.adsbygoogle = window.adsbygoogle || []).push({}); }); } catch {}
  const post = document.querySelector('.post[data-slug]');
  if (!post || post.dataset.comments !== '1') return;
  const slug = post.dataset.slug, list = document.getElementById('clist'), form = document.getElementById('cform'), count = document.getElementById('ccount');
  let all = [], replyTo = null;
  const ago = (d) => FR.ago(d);
  const item = (c, re) => `<div class="cmt ${re ? 're' : ''} ${c.mine ? 'mine' : ''}" id="c${c.id}"><span class="pav">${E((c.author || '?')[0].toUpperCase())}</span><div><b>${E(c.author)}</b><small>${ago(c.created_at)}</small><p>${E(c.body)}</p>${re ? '' : `<button type="button" data-re="${c.id}">Reply</button>`}</div></div>`;
  const draw = () => {
    const top = all.filter((c) => !c.parent_id);
    count.textContent = all.length ? `(${all.length})` : '';
    list.innerHTML = top.length ? top.map((c) => item(c, false) + all.filter((r) => r.parent_id === c.id).map((r) => item(r, true)).join('')).join('') : '<p class="muted">Be the first to share your thoughts.</p>';
    list.querySelectorAll('[data-re]').forEach((b) => (b.onclick = () => { replyTo = +b.dataset.re; const who = all.find((x) => x.id === replyTo); const ta = document.getElementById('cb'); if (ta) { ta.placeholder = 'Reply to ' + (who ? who.author : 'comment'); ta.focus(); ta.scrollIntoView({ block: 'center', behavior: 'smooth' }); } }));
  };
  const drawForm = () => {
    if (!FR.signedIn()) { form.innerHTML = `<div class="cbox"><p>Join the conversation. <a href="/login/?next=${encodeURIComponent(location.pathname + '#comments')}" style="color:var(--rose);font-weight:700">Log in</a> or <a href="/signup/" style="color:var(--rose);font-weight:700">create a free account</a> to comment.</p></div>`; return; }
    form.innerHTML = `<div class="cbox"><textarea id="cb" maxlength="1500" placeholder="Share your thoughts or ask a question" aria-label="Your comment"></textarea><div class="row"><span id="cn">0/1500</span><button class="btn btn-solid" id="cs" type="button">Post comment</button></div></div>`;
    const ta = document.getElementById('cb');
    ta.oninput = () => { document.getElementById('cn').textContent = ta.value.length + '/1500'; };
    document.getElementById('cs').onclick = async () => {
      const body = ta.value.trim(); if (body.length < 2) return FR.toast('Write a comment first.');
      const btn = document.getElementById('cs'); btn.disabled = true;
      try { const r = await FR.api('blog-comment', { slug, body, parentId: replyTo }); all.push(r.comment); ta.value = ''; replyTo = null; ta.placeholder = 'Share your thoughts or ask a question'; draw(); FR.toast('Comment posted'); }
      catch (e) { FR.toast(e.message); } finally { btn.disabled = false; }
    };
  };
  drawForm();
  FR.api('blog-comments', { slug }).then((r) => { all = r.comments || []; draw(); }).catch(() => { list.innerHTML = '<p class="muted">Comments could not load. Refresh to try again.</p>'; });
})();
