/* Loads one Adsterra unit inside a sandboxed frame so the ad network never touches the site itself. */
(() => {
  const q = new URLSearchParams(location.search), k = q.get('k') || '', w = +q.get('w') || 300, h = +q.get('h') || 250;
  if (!/^[0-9a-f]{32}$/.test(k) || ![[300, 250], [320, 50], [728, 90], [468, 60]].some((s) => s[0] === w && s[1] === h)) return;
  window.atOptions = { key: k, format: 'iframe', height: h, width: w, params: {} };
  const s = document.createElement('script'); s.setAttribute('data-cfasync', 'false'); s.src = 'https://bicea.org/22/' + k;
  document.body.appendChild(s);
})();
