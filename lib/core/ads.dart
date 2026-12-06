import 'dart:convert';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import '../features/auth/auth_repository.dart' show apiBaseUrl;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import '../state/app_state.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'theme.dart';
import 'upgrade_nudge.dart';

/// AdMob banner ads that sit quietly between books.
///
/// Banners are skipped on non-Android platforms and for VIP readers, and a slot
/// collapses completely when no ad is available so the list never has a gap.
/// Ads rules pulled from the server, so changes never need an app update. Falls back to sensible defaults offline.
class AdsCfg {
  AdsCfg._();
  static Map<String, dynamic> d = {
    'enabled': true,
    'banner': {'admob': false, 'adsterra': false},
    'list': {'first': 2, 'every': 3},
    'reader': {'fromChapter': 20, 'top': false, 'big': false},
    'nudge': {'enabled': false, 'afterSec': 50, 'everyChapters': 4, 'wait': 4, 'title': 'Read in peace', 'body': 'Those little ads keep the stories free. Upgrade to VIP and they vanish for good, plus 30 bonus ZUBA every day.', 'button': 'Go ad-free'},
    'video': {'enabled': true, 'perChapter': 3, 'minSeconds': 12, 'provider': 'webview', 'admobUnit': '', 'html': '', 'title': 'Watch to unlock', 'body': 'Watch {n} short videos to open this chapter for free, or go VIP and read with no ads at all.'},
    'adsterra': {'banner': 'ffcbfaf2999110eba82497b7c5a1b5fe', 'big': '78a3b81a8d79211bad83c31f128755ac'},
  };

  static Future<void> load() async {
    if (apiBaseUrl.isEmpty) return;
    try {
      final r = await http.post(Uri.parse('$apiBaseUrl/api/v1/ads-config'), headers: {'content-type': 'application/json'}, body: '{}').timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) d = _merge(d, jsonDecode(r.body) as Map<String, dynamic>);
    } catch (_) {}
  }

  static Map<String, dynamic> _merge(Map<String, dynamic> a, Map<String, dynamic> b) {
    final o = Map<String, dynamic>.from(a);
    b.forEach((k, v) => o[k] = (v is Map<String, dynamic> && a[k] is Map<String, dynamic>) ? _merge(a[k] as Map<String, dynamic>, v) : v);
    return o;
  }

  static Map<String, dynamic> sec(String k) => Map<String, dynamic>.from(d[k] as Map);
  static bool get enabled => d['enabled'] == true;
  static int num_(String s, String k, int def) => ((sec(s)[k] ?? def) as num).toInt();
  static String str(String s, String k) => '${sec(s)[k] ?? ''}';
  static bool flag(String s, String k) => sec(s)[k] == true;
}

class Ads {
  Ads._();

  // AdMob IDs for Fictiva Read. Google's test banner is used in debug builds.
  static const _bannerUnit = 'ca-app-pub-2436374827017344/9417172974';
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';

  static bool get supported => !kIsWeb && Platform.isAndroid;
  static String get bannerUnit => kReleaseMode ? _bannerUnit : _testBanner;

  static Future<void> init() async {
    if (!supported) return;
    await MobileAds.instance.initialize();
  }
}

/// One banner slot. Drop it between rows of a list.
class AdSlot extends StatefulWidget {
  /// [big] shows a 300x250 Adsterra unit under the AdMob banner, for the reader and other roomy spots.
  const AdSlot({super.key, this.big = false});
  final bool big;
  @override
  State<AdSlot> createState() => _AdSlotState();
}

class _AdSlotState extends State<AdSlot> {
  BannerAd? _ad;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (!Ads.supported || AppState.I.vip || !AdsCfg.enabled || !AdsCfg.flag('banner', 'admob')) return;
    _ad = BannerAd(
      adUnitId: Ads.bannerUnit,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => mounted ? setState(() => _ready = true) : null,
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    // Banner ads are retired: the only ads left are the videos before a free chapter opens.
    if (!Ads.supported || AppState.I.vip || !AdsCfg.enabled || !AdsCfg.flag('banner', 'admob') && !AdsCfg.flag('banner', 'adsterra')) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FrColors.line)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () => UpgradeNudge.show(context),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Sponsored', style: FrText.body(size: 9, color: FrColors.muted)),
              const SizedBox(width: 6),
              Text('· Go ad-free', style: FrText.body(size: 9, color: FrColors.orchid, weight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 4),
          if (_ready && ad != null) SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad)),
          if (_ready && ad != null) const SizedBox(height: 6),
          if (AdsCfg.flag('banner', 'adsterra')) (widget.big ? const AdsterraBox.big() : const AdsterraBox.banner()),
        ]),
      ),
    );
  }
}

/// Inserts an [AdSlot] after every [every] widgets, starting after [first].
List<Widget> withAds(List<Widget> items, {int? first_, int? every_}) {
  if (!AdsCfg.flag('banner', 'admob') && !AdsCfg.flag('banner', 'adsterra')) return items;
  final first = first_ ?? AdsCfg.num_('list', 'first', 2), every = every_ ?? AdsCfg.num_('list', 'every', 3);
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    out.add(items[i]);
    if (i + 1 >= first && (i + 1 - first) % every == 0 && i < items.length - 1) out.add(AdSlot(key: ValueKey('ad$i')));
  }
  return out;
}

/// For builder lists: number of rows once ads are mixed in (one ad after each [every] books).
int adItemCount(int n) { if (!AdsCfg.flag('banner', 'admob') && !AdsCfg.flag('banner', 'adsterra')) return n; final every = AdsCfg.num_('list', 'every', 3); return n + (n > 0 ? (n - 1) ~/ every : 0); }

/// Builds row [p] of a list mixed with ads: returns an ad on every (every+1)th position.
Widget adRow(int p, Widget Function(int bookIndex) book) {
  if (!AdsCfg.flag('banner', 'admob') && !AdsCfg.flag('banner', 'adsterra')) return book(p);
  final every = AdsCfg.num_('list', 'every', 3);
  if ((p + 1) % (every + 1) == 0) return AdSlot(key: ValueKey('ad$p'));
  return book(p - p ~/ (every + 1));
}


/// Adsterra iframe tag rendered in a tiny sandboxed web view (domain vivestafrica.com).
class AdsterraBox extends StatefulWidget {
  const AdsterraBox.banner({super.key}) : isBig = false, w = 320, h = 50;
  const AdsterraBox.big({super.key}) : isBig = true, w = 300, h = 250;
  final bool isBig;
  final int w, h;
  String get key_ => AdsCfg.str('adsterra', isBig ? 'big' : 'banner');
  @override
  State<AdsterraBox> createState() => _AdsterraBoxState();
}

class _AdsterraBoxState extends State<AdsterraBox> {
  WebViewController? _c;

  @override
  void initState() {
    super.initState();
    if (!Ads.supported) return;
    final html = '<!DOCTYPE html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">'
        '<style>html,body{margin:0;padding:0;background:#fff;overflow:hidden}body{display:flex;align-items:center;justify-content:center;height:100vh}</style></head><body>'
        "<script>atOptions={'key':'${widget.key_}','format':'iframe','height':${widget.h},'width':${widget.w},'params':{}};</script>"
        '<script data-cfasync="false" src="https://bicea.org/22/${widget.key_}"></script></body></html>';
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) {
        // The first load is ours; any later top-level jump is an ad click, so open it outside the app.
        if (r.isMainFrame && !r.url.startsWith('https://vivestafrica.com') && !r.url.startsWith('about:') && !r.url.startsWith('data:')) {
          launchUrl(Uri.parse(r.url), mode: LaunchMode.externalApplication);
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
      }))
      ..loadHtmlString(html, baseUrl: 'https://vivestafrica.com/');
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return const SizedBox.shrink();
    return SizedBox(width: widget.w.toDouble(), height: widget.h.toDouble(), child: ClipRRect(borderRadius: BorderRadius.circular(8), child: WebViewWidget(controller: c)));
  }
}
