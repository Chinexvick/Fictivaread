import 'package:flutter/material.dart';
import '../growth/growth.dart';
import '../../core/pay_flow.dart';
import 'package:flutter/services.dart';
import '../../core/ads.dart';
import '../../core/narrator.dart';
import '../../core/upgrade_nudge.dart';
import '../../core/video_gate.dart';
import '../profile/extras.dart' show VipScreen;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../profile/wallet_screen.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.book, required this.chapter});
  final Book book;
  final int chapter;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> with WidgetsBindingObserver {
  int _turns = 0;
  DateTime _lastAd = DateTime.now();
  bool _adOpen = false;

  /// Break ad for free readers: every few chapters (5 long, 3 short) and when the screen is unlocked again.
  Future<void> _breakAd() async {
    final s = AppState.I;
    if (_adOpen || !mounted || s.vip || !AdsCfg.enabled || !AdsCfg.flag('video', 'enabled')) return;
    if (widget.book.isShort && s.shortUntil != null && s.shortUntil!.isAfter(DateTime.now())) return;
    if (DateTime.now().difference(_lastAd).inSeconds < 45) return;
    _adOpen = true;
    await Navigator.of(context).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const VideoAdScreen(seconds: 5, index: 1, total: 1)));
    _adOpen = false;
    _lastAd = DateTime.now();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      _breakAd();
    } else if (st == AppLifecycleState.paused) {
      _wasPaused = true;
    }
  }

  bool _wasPaused = false;

  late int _ch = widget.chapter.clamp(1, widget.book.chapters < 1 ? 1 : widget.book.chapters);
  final _s = AppState.I;
  final _scroll = ScrollController();
  Future<(String, String)>? _text;
  double _read = 0;
  final _tts = FlutterTts();
  static const _secure = MethodChannel('fictiva/secure');
  bool _speaking = false;

  final _narrator = Narrator();

  Future<void> _listen() async {
    try {
      if (_speaking) {
        await _narrator.stop();
        await _tts.stop();
        if (mounted) setState(() => _speaking = false);
        return;
      }
      final t = await _text;
      if (t == null || !mounted) return;
      final v = await pickVoice(context);
      if (v == null || !mounted) return;
      setState(() => _speaking = true);
      final err = _s.narratorReady ? await _narrator.play(widget.book, _ch, v) : 'phone';
      if (!mounted) return;
      if (err == null) return setState(() => _speaking = false);
      // The narrator is not available (or the network dropped): read with the phone's own voice, male or female.
      final male = v >= 2;
      _tts.setCompletionHandler(() => mounted ? setState(() => _speaking = false) : null);
      _tts.setCancelHandler(() => mounted ? setState(() => _speaking = false) : null);
      await _tts.setSpeechRate(.5);
      await _tts.setPitch(male ? .7 : 1.15);
      final body = t.$2.length > 3800 ? t.$2.substring(0, 3800) : t.$2;
      await _tts.speak('${t.$1.isEmpty ? 'Chapter $_ch' : t.$1}. $body');
    } catch (_) {
      if (mounted) {
        setState(() => _speaking = false);
        toast(context, 'Listening is not available on this device.');
      }
    }
  }

  static const _bg = [Color(0xFFFAF8F6), Color(0xFFF3E7D3), Color(0xFF0E0A12)];
  static const _fg = [Color(0xFF2B0E19), Color(0xFF3B2A1A), Color(0xFFE6DDEB)];
  Color get bg => _bg[_s.readerTheme];
  Color get fg => _fg[_s.readerTheme];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(() {
      if (!_scroll.hasClients || _scroll.position.maxScrollExtent <= 0) return;
      final v = (_scroll.offset / _scroll.position.maxScrollExtent).clamp(0.0, 1.0);
      if ((v - _read).abs() > .01) setState(() => _read = v);
    });
    _secure.invokeMethod('on').catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _secure.invokeMethod('off').catchError((_) {});
    _tts.stop();
    _narrator.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _gate;
  bool _checking = false;

  Future<void> _load() async {
    if (!_s.canRead(widget.book, _ch) || _checking) return;
    _checking = true;
    final ch = _ch;
    // Free chapters cost a few video ads on the free plan; the server decides.
    final gate = _isFree(widget.book, ch) && AdsCfg.enabled && AdsCfg.flag('video', 'enabled') ? await _s.adStatus(widget.book, ch) : null;
    _checking = false;
    if (!mounted || ch != _ch) return;
    if (gate != null) return setState(() => _gate = gate);
    _s.setProgress(widget.book, _ch);
    setState(() {
      _gate = null;
      _read = 0;
      _text = _s.chapter(widget.book, _ch);
    });
  }

  void _go(int c) {
    if (c < 1 || c > widget.book.chapters) return;
    if (_speaking) {
      _tts.stop();
      _narrator.stop();
    }
    setState(() {
      _ch = c;
      _gate = null;
      _text = null;
      _speaking = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load();
    if (_isFree(widget.book, c)) UpgradeNudge.onChapterTurn(context);
    _turns++;
    final every = ((AppState.I.cfg[widget.book.isShort ? 'adsBetweenShort' : 'adsBetweenLong'] ?? (widget.book.isShort ? 3 : 5)) as num).toInt();
    if (every > 0 && _turns % every == 0) _breakAd();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final open = _s.canRead(b, _ch);
        if (open && _text == null && _gate == null && !_checking) WidgetsBinding.instance.addPostFrameCallback((_) => mounted && _text == null ? _load() : null);
        return Scaffold(
          backgroundColor: bg,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(children: [
                  IconButton(icon: Icon(Icons.arrow_back_rounded, color: fg), onPressed: () => Navigator.pop(context)),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14, color: fg, weight: FontWeight.w800)),
                      Text('Chapter $_ch of ${b.chapters}', style: FrText.body(size: 11.5, color: fg.withValues(alpha: .6))),
                    ]),
                  ),
                  if (open) IconButton(icon: Icon(_speaking ? Icons.stop_circle_outlined : Icons.headphones_rounded, color: _speaking ? FrColors.orchid : fg), onPressed: _listen),
                  IconButton(icon: Icon(Icons.format_list_bulleted_rounded, color: fg), onPressed: _chapters),
                  IconButton(icon: Icon(Icons.text_fields_rounded, color: fg), onPressed: _settings),
                ]),
              ),
              LinearProgressIndicator(value: open ? _read : 0, minHeight: 2.5, backgroundColor: fg.withValues(alpha: .08), color: _s.readerTheme == 2 ? const Color(0xFFF2C46A) : FrColors.plum),
              Expanded(
                child: !open
                    ? _locked(b)
                    : _gate != null
                        ? VideoGate(key: ValueKey('g${b.id}$_ch'), book: b, chapter: _ch, gate: _gate!, fg: fg, onOpen: () { setState(() => _gate = null); _load(); })
                        : FutureBuilder<(String, String)>(
                        future: _text,
                        builder: (_, snap) {
                          if (snap.hasError) {
                            WidgetsBinding.instance.addPostFrameCallback((_) => mounted && _text != null ? setState(() => _text = null) : null);
                            return const SizedBox.shrink();
                          }
                          if (!snap.hasData) return Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg)));
                          final (title, body) = snap.data!;
                          return ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(24, 26, 24, 40), children: [
                            if (AdsCfg.flag('reader', 'top') && _ch >= AdsCfg.num_('reader', 'fromChapter', 20) && !_s.vip && _isFree(b, _ch)) const Padding(padding: EdgeInsets.only(bottom: 14), child: AdSlot()),
                            Text('CHAPTER $_ch', style: FrText.body(size: 11.5, color: fg.withValues(alpha: .55), weight: FontWeight.w800).copyWith(letterSpacing: 2)),
                            const SizedBox(height: 8),
                            Text(title.isEmpty ? 'Chapter $_ch' : title, style: GoogleFonts.playfairDisplay(fontSize: 30, height: 1.15, fontWeight: FontWeight.w800, color: fg)),
                            const SizedBox(height: 22),
                            Text(body, style: GoogleFonts.lora(fontSize: _s.fontSize, height: 1.8, color: fg)),
                            const SizedBox(height: 34),
                            if (_ch >= AdsCfg.num_('reader', 'fromChapter', 20) && !_s.vip && _isFree(b, _ch)) _adBlock(),
                            _reactions(b),
                            Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => showChapterComments(context, b, _ch), icon: const Icon(Icons.forum_outlined, size: 18), label: const Text('Comments'))),
                            const SizedBox(height: 26),
                            if (_ch < b.chapters)
                              PillButton(label: 'Next chapter', style: _s.readerTheme == 2 ? PillStyle.outline : PillStyle.dark, onPressed: () => _go(_ch + 1))
                            else
                              Center(child: Text(b.status == 'Completed' ? 'The end.' : 'You are all caught up. New chapters land here.', textAlign: TextAlign.center, style: FrText.body(size: 13.5, color: fg.withValues(alpha: .6)))),
                          ]);
                        },
                      ),
              ),
              Container(
                decoration: BoxDecoration(border: Border(top: BorderSide(color: fg.withValues(alpha: .08)))),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(children: [
                  TextButton.icon(onPressed: _ch > 1 ? () => _go(_ch - 1) : null, style: TextButton.styleFrom(foregroundColor: fg, disabledForegroundColor: fg.withValues(alpha: .3)), icon: const Icon(Icons.chevron_left_rounded), label: const Text('Previous')),
                  const Spacer(),
                  TextButton.icon(onPressed: _ch < b.chapters ? () => _go(_ch + 1) : null, style: TextButton.styleFrom(foregroundColor: fg, disabledForegroundColor: fg.withValues(alpha: .3)), icon: const Icon(Icons.chevron_right_rounded), label: const Text('Next'), iconAlignment: IconAlignment.end),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  /// Chapters read without paying coins or a subscription carry a banner from chapter 20 on.
  bool _isFree(Book b, int ch) => b.mono == Monetisation.free || ch <= b.freeChapters;

  // Banner ads are gone from the reader; the only ads are the videos that open a free chapter.
  Widget _adBlock() => const SizedBox.shrink();

  static const _rx = [('love', '\u2764\uFE0F'), ('fire', '\uD83D\uDD25'), ('cry', '\uD83D\uDE2D'), ('shock', '\uD83D\uDE31'), ('laugh', '\uD83D\uDE02')];

  Widget _reactions(Book b) {
    final k = '${b.id}:$_ch';
    final counts = _s.reactions[k] ?? const {};
    final mine = _s.myReaction[k];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: fg.withValues(alpha: .05), borderRadius: BorderRadius.circular(26)),
      child: Column(children: [
        Text('How did this chapter feel?', style: FrText.body(size: 14, color: fg, weight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final (id, e) in _rx)
            GestureDetector(
              onTap: () {
                if (gate(context)) _s.react(b, _ch, id);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 54,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: mine == id ? fg.withValues(alpha: .14) : Colors.transparent, borderRadius: BorderRadius.circular(18), border: Border.all(color: mine == id ? fg.withValues(alpha: .5) : Colors.transparent)),
                child: Column(children: [AnimatedScale(scale: mine == id ? 1.25 : 1, duration: const Duration(milliseconds: 220), curve: Curves.easeOutBack, child: Text(e, style: const TextStyle(fontSize: 24))), const SizedBox(height: 2), Text('${counts[id] ?? 0}', style: FrText.body(size: 11.5, color: fg.withValues(alpha: .7), weight: FontWeight.w700))]),
              ),
            ),
        ]),
        if (b.authorId != 'me') ...[
          Divider(height: 28, color: fg.withValues(alpha: .1)),
          Row(children: [
            Icon(Icons.card_giftcard_rounded, color: fg, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text('Loved it? Send ${b.author.split(' ').first} a gift.', style: FrText.body(size: 13, color: fg, weight: FontWeight.w600))),
            for (final a in const [5, 20])
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: GestureDetector(
                  onTap: () {
                    if (!gate(context)) return;
                    toast(context, _s.tip(b, a) ? 'You sent $a ZUBA to ${b.author}.' : 'You need more ZUBA for that gift.');
                  },
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(30)), child: Text('$a', style: FrText.body(size: 12.5, color: bg, weight: FontWeight.w800))),
                ),
              ),
          ]),
        ],
      ]),
    );
  }

  Widget _locked(Book b) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 84, height: 84, decoration: BoxDecoration(color: fg.withValues(alpha: .08), shape: BoxShape.circle), child: Icon(Icons.lock_rounded, size: 36, color: fg)),
            const SizedBox(height: 18),
            Text('Chapter $_ch is locked', textAlign: TextAlign.center, style: FrText.display(size: 28, color: fg)),
            const SizedBox(height: 8),
            Text(b.mono == Monetisation.coins ? 'Unlock it once with ${b.coinPrice} ZUBA and it is yours to keep. You have ${_s.spendable} ZUBA.' : 'Subscribe for \$${(b.tierNaira / 100).toStringAsFixed(2)} and read every chapter of this story for 30 days.', textAlign: TextAlign.center, style: FrText.body(size: 14, color: fg.withValues(alpha: .7))),
            const SizedBox(height: 24),
            if (b.mono == Monetisation.coins)
              PillButton(
                label: 'Unlock · ${b.coinPrice} ZUBA',
                style: _s.readerTheme == 2 ? PillStyle.outline : PillStyle.dark,
                icon: Icons.lock_open_rounded,
                onPressed: () {
                  if (!gate(context)) return;
                  if (!_s.unlockChapter(b, _ch)) {
                    toast(context, 'You need more ZUBA for this chapter.');
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen()));
                  } else {
                    _load();
                  }
                },
              )
            else
              PillButton(
                label: 'Subscribe · \$${(b.tierNaira / 100).toStringAsFixed(2)} / 30 days',
                style: _s.readerTheme == 2 ? PillStyle.outline : PillStyle.dark,
                icon: Icons.workspace_premium_rounded,
                onPressed: () async {
                  if (!gate(context)) return;
                  final ok = await payFlow(context, {'kind': 'sub', 'bookId': b.id});
                  if (ok) _load();
                },
              ),
            const SizedBox(height: 10),
            if (b.mono == Monetisation.coins) TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())), style: TextButton.styleFrom(foregroundColor: fg), child: const Text('Get more ZUBA')),
          ]),
        ),
      );

  void _chapters() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          maxChildSize: .92,
          builder: (_, sc) => ListView.builder(
            controller: sc,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
            itemCount: widget.book.chapters + 1,
            itemBuilder: (_, i) {
              if (i == 0) return Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8), child: Text('Chapters', style: FrText.display(size: 24)));
              final open = _s.canRead(widget.book, i);
              return ListTile(
                selected: i == _ch,
                selectedTileColor: FrColors.chip,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: Text(i.toString().padLeft(2, '0'), style: FrText.display(size: 18, color: i == _ch ? FrColors.plum : const Color(0xFFBFB5C5))),
                title: Text(widget.book.chapterTitles[i] ?? 'Chapter $i', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w700)),
                trailing: open ? null : const Icon(Icons.lock_rounded, size: 17, color: FrColors.muted),
                onTap: () {
                  Navigator.pop(ctx);
                  _go(i);
                },
              );
            },
          ),
        ),
      );

  void _settings() => showModalBottomSheet(
        context: context,
        builder: (_) => StatefulBuilder(
          builder: (c, set) => Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Reading', style: FrText.display(size: 24)),
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.text_decrease_rounded),
                Expanded(
                  child: Slider(
                    value: _s.fontSize,
                    min: 14,
                    max: 26,
                    onChanged: (v) {
                      set(() {});
                      setState(() => _s.fontSize = v);
                    },
                    onChangeEnd: (_) => _s.saveReaderPrefs(),
                  ),
                ),
                const Icon(Icons.text_increase_rounded),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        set(() {});
                        setState(() => _s.readerTheme = i);
                        _s.saveReaderPrefs();
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: _bg[i], borderRadius: BorderRadius.circular(18), border: Border.all(color: _s.readerTheme == i ? FrColors.ink : FrColors.line, width: _s.readerTheme == i ? 2 : 1)),
                        child: Text(const ['Paper', 'Sepia', 'Night'][i], style: FrText.body(size: 13.5, color: _fg[i], weight: FontWeight.w800)),
                      ),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      );
}
