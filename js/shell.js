/* Shared header and footer for inner pages. */
(() => {
  const h = document.getElementById('hdr'), f = document.getElementById('ftr');
  const si = FR.signedIn();
  if (h) h.innerHTML = `<header class="top sc"><div class="wrap bar"><a class="brand" href="/" aria-label="Fictiva Read home"><img src="/img/full_wine.webp" alt="Fictiva Read" width="112" height="66"></a><nav class="hdr-links" aria-label="Main"><a href="/#popular">Browse</a><a href="/#trending">Trending</a><a href="/blog/">Blog</a><a href="/me/#a-write">Write</a></nav><div class="tools"><a class="btn btn-ghost2" href="/#download">Get the app</a>${si ? '<a class="btn btn-solid" href="/me/">My account</a>' : '<a class="btn btn-solid" href="/login/">Log in</a>'}</div></div></header>`;
  if (f) f.innerHTML = `<footer class="foot-min"><div class="wrap"><p><a href="/">Home</a><a href="/blog/">Blog</a><a href="/me/#a-write">Write a story</a><a href="/#download">Download the app</a><a id="sup" href="mailto:info@fictivaread.com">info@fictivaread.com</a></p><p style="margin-top:8px">© ${new Date().getFullYear()} Fictiva Read</p></div></footer>`;
})();
