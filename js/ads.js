/* Google ads (AdSense auto ads). Skipped for VIP readers, and until a publisher ID is set. */
(() => {
  const CLIENT = 'ca-pub-2436374827017344';
  try { if (localStorage.getItem('fr_vip') === '1') return; } catch {}
  if (!CLIENT || document.querySelector('script[data-fr-ads]')) return;
  const s = document.createElement('script');
  s.async = true; s.crossOrigin = 'anonymous'; s.dataset.frAds = '1';
  s.src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=' + CLIENT;
  document.head.appendChild(s);
})();
