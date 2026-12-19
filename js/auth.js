(() => {
  const card = document.getElementById('card');
  let mode = document.body.dataset.mode, email = '';
  const next = (() => { const n = new URLSearchParams(location.search).get('next') || '/me/'; return n.startsWith('/') && !n.startsWith('//') ? n : '/me/'; })();
  const head = (t, l) => `<img class="lg" src="/img/symbol.webp" alt="" width="64" height="64"><h1>${t}</h1><p class="lead">${l}</p><div class="err" id="err" role="alert"></div>`;
  const setErr = (m) => { const e = document.getElementById('err'); if (e) e.textContent = m || ''; };
  const busy = (btn, on, txt) => { btn.disabled = on; if (txt) btn.textContent = on ? 'Please wait…' : txt; };
  const countries = ['Nigeria', 'Ghana', 'Kenya', 'South Africa', 'United Kingdom', 'United States', 'Canada', 'Other'];
  const subOf = (t) => { try { return JSON.parse(atob(String(t).split('.')[1].replace(/-/g, '+').replace(/_/g, '/'))).sub || ''; } catch { return ''; } };
  const done = (r) => {
    FR.tok.set(r.token);
    /* Only a brand-new account counts: the server says isNew just once, when the account is created. */
    let wait = 0;
    if (r.isNew === true) { const id = subOf(r.token); if (id && FR.px('CompleteRegistration', { status: true, content_name: 'Fictiva Read account' }, { key: 'reg:' + id, forever: true })) wait = 400; }
    const go = () => { if (r.onboarded === false) return setup(); location.href = next; };
    wait ? setTimeout(go, wait) : go();
  };

  function login() {
    card.innerHTML = head('Welcome back', 'Log in with your Fictiva Read app details.') + `<form id="f"><label class="fld"><span>Email</span><input type="email" id="e" autocomplete="email" required maxlength="254"></label><label class="fld"><span>Password</span><input type="password" id="p" autocomplete="current-password" required maxlength="200"></label><button class="btn btn-solid btn-lg" id="b">Log in</button></form><p class="auth-alt"><a href="#" id="fg">Forgot password?</a></p><p class="auth-alt">New here? <a href="/signup/">Create an account</a></p>`;
    document.getElementById('fg').onclick = (e) => { e.preventDefault(); mode = 'reset'; codeStep(document.getElementById('e').value.trim()); };
    document.getElementById('f').onsubmit = async (e) => {
      e.preventDefault(); setErr(''); const b = document.getElementById('b'); busy(b, true, 'Log in');
      try { done(await FR.auth('login', { email: document.getElementById('e').value.trim(), password: document.getElementById('p').value })); }
      catch (er) { setErr(er.message); busy(b, false, 'Log in'); }
    };
  }
  function codeStep(prefill = '') {
    const reset = mode === 'reset';
    card.innerHTML = head(reset ? 'Reset your password' : 'Create your account', reset ? 'We will email you a 6-digit code.' : 'Join readers and authors. We will email you a 6-digit code.') + `<form id="f"><label class="fld"><span>Email</span><input type="email" id="e" value="${FR.esc(prefill)}" autocomplete="email" required maxlength="254"></label><button class="btn btn-solid btn-lg" id="b">Send code</button></form><p class="auth-alt">${reset ? '<a href="/login/">Back to log in</a>' : 'Have an account? <a href="/login/">Log in</a>'}</p>`;
    document.getElementById('f').onsubmit = async (e) => {
      e.preventDefault(); setErr(''); const b = document.getElementById('b'); busy(b, true, 'Send code'); email = document.getElementById('e').value.trim().toLowerCase();
      try { await FR.auth('request-otp', { email, mode }); verify(); } catch (er) { setErr(er.message); busy(b, false, 'Send code'); }
    };
  }
  function verify() {
    card.innerHTML = head('Check your email', `We sent a code to ${FR.esc(email)}.`) + `<form id="f"><label class="fld"><span>6-digit code</span><input id="c" inputmode="numeric" pattern="\\d{6}" maxlength="6" autocomplete="one-time-code" required></label><label class="fld"><span>${mode === 'reset' ? 'New password' : 'Choose a password'} (8+ characters)</span><input type="password" id="p" minlength="8" maxlength="200" autocomplete="new-password" required></label><button class="btn btn-solid btn-lg" id="b">Continue</button></form>`;
    document.getElementById('f').onsubmit = async (e) => {
      e.preventDefault(); setErr(''); const b = document.getElementById('b'); busy(b, true, 'Continue');
      try { done(await FR.auth('verify-otp', { email, code: document.getElementById('c').value.trim(), password: document.getElementById('p').value })); } catch (er) { setErr(er.message); busy(b, false, 'Continue'); }
    };
  }
  function setup() {
    card.innerHTML = head('Set up your profile', 'Your pen name and full name are locked once saved. Contact info@fictivaread.com to change them later.') + `<form id="f"><label class="fld"><span>Pen name (shown publicly)</span><input id="n" minlength="2" maxlength="40" required></label><label class="fld"><span>Full name (private)</span><input id="fn" maxlength="80" required></label><label class="fld"><span>Country</span>${FRWorld.field('co', { value: 'Nigeria' })}</label><button class="btn btn-solid btn-lg" id="b">Finish</button></form>`;
    FRWorld.wire(card);
    document.getElementById('f').onsubmit = async (e) => {
      e.preventDefault(); setErr(''); const b = document.getElementById('b'); busy(b, true, 'Finish');
      try { await FR.api('profile', { name: document.getElementById('n').value.trim(), fullName: document.getElementById('fn').value.trim(), country: document.getElementById('co').value, onboarded: true }); const cf = await FR.config(); await FRGuide.show('reader', cf.readerGuidelines, FR); location.href = next; } catch (er) { setErr(er.message); busy(b, false, 'Finish'); }
    };
  }
  if (FR.signedIn()) { location.replace(next); return; }
  mode === 'signup' ? codeStep() : login();
})();
