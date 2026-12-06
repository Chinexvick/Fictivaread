import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import 'package:webview_flutter/webview_flutter.dart';
import '../data/models.dart';
import '../features/profile/extras.dart';
import '../state/app_state.dart';
import 'ads.dart';
import 'theme.dart';
import 'widgets/common.dart';

/// Gate shown instead of a free chapter: the reader watches a few short videos to open it.
/// Rules (how many videos, which provider, the ad tag) come from the server.
class VideoGate extends StatefulWidget {
  const VideoGate({super.key, required this.book, required this.chapter, required this.gate, required this.fg, required this.onOpen});
  final Book book;
  final int chapter;
  final Map<String, dynamic> gate;
  final Color fg;
  final VoidCallback onOpen;
  @override
  State<VideoGate> createState() => _VideoGateState();
}

class _VideoGateState extends State<VideoGate> {
  late int _have = ((widget.gate['have'] ?? 0) as num).toInt();
  late final int _need = ((widget.gate['need'] ?? 3) as num).toInt();
  bool _busy = false;

  Future<void> _watch() async {
    setState(() => _busy = true);
    final s = await AppState.I.adStart(widget.book, widget.chapter);
    if (!mounted) return;
    if (s == null) {
      setState(() => _busy = false);
      return toast(context, AppState.I.lastError ?? 'Could not start the video. Try again.');
    }
    if (s['open'] == true) return widget.onOpen();
    final secs = ((s['minSeconds'] ?? 12) as num).toInt();
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => VideoAdScreen(seconds: secs, index: _have + 1, total: _need)));
    if (!mounted) return;
    if (ok != true) return setState(() => _busy = false);
    final d = await AppState.I.adDone('${s['token']}');
    if (!mounted) return;
    if (d == null) {
      setState(() => _busy = false);
      return toast(context, AppState.I.lastError ?? 'That video did not count. Please try again.');
    }
    setState(() {
      _have = ((d['have'] ?? _have) as num).toInt();
      _busy = false;
    });
    if (d['unlocked'] == true) widget.onOpen();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.fg;
    final body = AdsCfg.str('video', 'body').replaceAll('{n}', '$_need');
    return ListView(padding: const EdgeInsets.fromLTRB(24, 36, 24, 40), children: [
      Center(child: Container(width: 84, height: 84, decoration: BoxDecoration(shape: BoxShape.circle, color: FrColors.plum.withValues(alpha: .1)), child: const Icon(Icons.play_circle_fill_rounded, size: 52, color: FrColors.plum))),
      const SizedBox(height: 18),
      Text(AdsCfg.str('video', 'title'), textAlign: TextAlign.center, style: FrText.display(size: 26, color: fg)),
      const SizedBox(height: 8),
      Text('Chapter ${widget.chapter}', textAlign: TextAlign.center, style: FrText.body(size: 12.5, color: fg.withValues(alpha: .6), weight: FontWeight.w800)),
      const SizedBox(height: 12),
      Text(body, textAlign: TextAlign.center, style: FrText.body(size: 14, color: fg.withValues(alpha: .75))),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < _need; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 6),
            width: 46,
            height: 46,
            decoration: BoxDecoration(shape: BoxShape.circle, color: i < _have ? FrColors.plum : Colors.transparent, border: Border.all(color: FrColors.plum, width: 2)),
            child: Icon(i < _have ? Icons.check_rounded : Icons.play_arrow_rounded, color: i < _have ? Colors.white : FrColors.plum),
          ),
      ]),
      const SizedBox(height: 8),
      Text('$_have of $_need watched', textAlign: TextAlign.center, style: FrText.body(size: 12, color: fg.withValues(alpha: .6))),
      const SizedBox(height: 22),
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: FrColors.plum, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
        onPressed: _busy ? null : _watch,
        icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.play_arrow_rounded),
        label: Text(_have == 0 ? 'Watch video 1 of $_need' : 'Watch video ${_have + 1} of $_need', style: FrText.body(size: 15, color: Colors.white, weight: FontWeight.w800)),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: FrColors.plum, side: const BorderSide(color: FrColors.plum), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipScreen())),
        icon: const Icon(Icons.workspace_premium_rounded),
        label: Text('Go VIP, no ads ever', style: FrText.body(size: 14.5, color: FrColors.plum, weight: FontWeight.w800)),
      ),
    ]);
  }
}

/// Plays one video ad. The close button only unlocks after the required seconds.
class VideoAdScreen extends StatefulWidget {
  const VideoAdScreen({super.key, required this.seconds, required this.index, required this.total});
  final int seconds, index, total;
  @override
  State<VideoAdScreen> createState() => _VideoAdScreenState();
}

class _VideoAdScreenState extends State<VideoAdScreen> {
  late int _left = widget.seconds;
  Timer? _t;
  WebViewController? _web;
  RewardedAd? _rewarded;
  bool _earned = false;

  @override
  void initState() {
    super.initState();
    final provider = AdsCfg.str('video', 'provider');
    final unit = AdsCfg.str('video', 'admobUnit');
    if (provider == 'admob' && unit.isNotEmpty && Ads.supported) {
      RewardedAd.load(
        adUnitId: unit,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewarded = ad;
            ad.fullScreenContentCallback = FullScreenContentCallback(onAdDismissedFullScreenContent: (a) {
              a.dispose();
              if (mounted) Navigator.pop(context, _earned);
            });
            ad.show(onUserEarnedReward: (_, __) => _earned = true);
          },
          onAdFailedToLoad: (_) => _startWeb(),
        ),
      );
      return;
    }
    _startWeb();
  }

  void _startWeb() {
    if (!mounted) return;
    final custom = AdsCfg.str('video', 'html');
    final box = custom.isNotEmpty ? custom : "<script>atOptions={'key':'${AdsCfg.str('adsterra', 'big')}','format':'iframe','height':250,'width':300,'params':{}};</script><script data-cfasync=\"false\" src=\"https://bicea.org/22/${AdsCfg.str('adsterra', 'big')}\"></script>";
    final html = '<!DOCTYPE html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"><style>html,body{margin:0;background:#0E0A12;height:100%}body{display:flex;align-items:center;justify-content:center}</style></head><body>$box</body></html>';
    setState(() {
      _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFF0E0A12))
        ..loadHtmlString(html, baseUrl: 'https://vivestafrica.com/');
    });
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) {
        t.cancel();
        _earned = true;
      }
      if (mounted) setState(() => _left = (_left - 1).clamp(0, 999));
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _rewarded?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _earned;
    return PopScope(
      canPop: done,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E0A12),
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Text('Video ${widget.index} of ${widget.total}', style: FrText.body(size: 13, color: Colors.white70, weight: FontWeight.w800)),
                const Spacer(),
                done
                    ? FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFF2C46A), foregroundColor: const Color(0xFF45081E)), onPressed: () => Navigator.pop(context, true), child: const Text('Continue'))
                    : Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)), child: Text('Reward in ${_left}s', style: FrText.body(size: 12, color: Colors.white, weight: FontWeight.w800))),
              ]),
            ),
            Expanded(child: Center(child: _web == null ? const CircularProgressIndicator(color: Colors.white54) : SizedBox(width: 340, height: 300, child: ClipRRect(borderRadius: BorderRadius.circular(14), child: WebViewWidget(controller: _web!))))),
            Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), child: Text('Stay on this screen until the timer ends.', textAlign: TextAlign.center, style: FrText.body(size: 12, color: Colors.white54))),
          ]),
        ),
      ),
    );
  }
}
