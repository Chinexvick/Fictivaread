/* Cover helper: uses the uploaded cover, or draws a clean typographic cover from the book's colours. */
(() => {
  const wrap = (t) => { const w = String(t).split(' '), L = []; let l = ''; w.forEach((x) => { if ((l + ' ' + x).trim().length > 13 && l) { L.push(l); l = x; } else l = (l + ' ' + x).trim(); }); L.push(l); return L.slice(0, 5); };
  FR.cover = (b) => {
    if (b.cover_asset || b.cover) return `<img src="${FR.esc(b.cover || FR.assetUrl(b.cover_asset))}" alt="${FR.esc(b.title)} cover" loading="lazy" width="200" height="300">`;
    const c = (b.colors && b.colors.length ? b.colors : ['#7A1238', '#D23B74']).map((x) => (/^#?[0-9a-fA-F]{6}$/.test(x) ? (x[0] === '#' ? x : '#' + x) : '#7A1238'));
    const L = wrap(b.title), fs = L.length <= 2 ? 24 : L.length === 3 ? 20 : 17, y0 = 170 - ((L.length - 1) * fs * 1.15) / 2;
    return `<svg viewBox="0 0 200 300" role="img" aria-label="${FR.esc(b.title)} cover"><defs><linearGradient id="cg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${c[0]}"/><stop offset="1" stop-color="${c[1] || c[0]}"/></linearGradient></defs><rect width="200" height="300" fill="url(#cg)"/><circle cx="150" cy="60" r="70" fill="#fff" opacity=".08"/><text text-anchor="middle" x="100" font-family="Georgia,serif" font-weight="700" font-size="${fs}" fill="#fff">${L.map((t, i) => `<tspan x="100" y="${y0 + i * fs * 1.15}">${FR.esc(t)}</tspan>`).join('')}</text><text x="100" y="272" text-anchor="middle" font-family="sans-serif" font-size="11" letter-spacing="2" fill="#F2C46A">${FR.esc(String(b.author || '').toUpperCase().slice(0, 22))}</text></svg>`;
  };
})();
