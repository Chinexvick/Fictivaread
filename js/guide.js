/* Guidelines pop-up: readers agree during onboarding, authors agree before using the Author Studio. */
window.FRGuide = (() => {
  const E = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const body = (t) => String(t || '').split(/\n{2,}/).map((p) => `<p>${E(p).replace(/\n/g, '<br>')}</p>`).join('');
  function show(kind, text, FR) {
    return new Promise((ok) => {
      const d = document.createElement('div');
      d.className = 'gmodal';
      d.setAttribute('role', 'dialog');
      d.setAttribute('aria-modal', 'true');
      const author = kind === 'author';
      d.innerHTML = `<div class="gm-in gd-in"><h2>${author ? 'Author guidelines' : 'Community guidelines'}</h2><div class="gd-body" tabindex="0">${body(text)}</div><div class="err" id="gd-err" role="alert"></div><div class="gm-act"><button class="btn btn-solid" id="gd-ok">${author ? 'I agree' : 'OK, I agree'}</button></div></div>`;
      document.body.appendChild(d);
      const b = d.querySelector('#gd-ok');
      b.onclick = async () => {
        b.disabled = true;
        try { await FR.api('accept-guidelines', { kind: author ? 'author' : 'reader' }); d.remove(); ok(true); }
        catch (er) { d.querySelector('#gd-err').textContent = er.message || 'Could not save. Try again.'; b.disabled = false; }
      };
    });
  }
  return { show };
})();
