import 'dart:ui';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import '../growth/growth.dart';
import '../../core/images.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../author/author_center.dart';
import '../reader/reader_screen.dart';

class BookDetail extends StatefulWidget {
  const BookDetail({super.key, required this.book});
  final Book book;
  @override
  State<BookDetail> createState() => _BookDetailState();
}

class _BookDetailState extends State<BookDetail> {
  Book get book => widget.book;
  final _s = AppState.I;
  List<Review> _reviews = [];
  bool _allChapters = false;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    final r = await _s.bookInfo(book);
    if (mounted) setState(() => _reviews = r);
  }

  String get _rule => switch (book.mono) {
        Monetisation.free => 'Free to read. Every chapter.',
        Monetisation.coins => 'First ${book.freeChapters} chapters free, then ${book.coinPrice} ZUBA per chapter.',
        Monetisation.tier => 'First ${book.freeChapters} chapters free, then \$${(book.tierNaira / 100).toStringAsFixed(2)} for 30 days of full access.',
      };

  void _read(int ch) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(book: book, chapter: ch)));

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final p = s.progress[book.id] ?? 0;
        final mine = book.authorId == 'me';
        final shown = _allChapters || book.chapters <= 8 ? book.chapters : 8;
        return Scaffold(
          body: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 420,
                child: Stack(fit: StackFit.expand, children: [
                  ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: Image(image: coverImage(book, width: 300), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: FrColors.plumDeep))),
                  Container(color: Colors.black.withValues(alpha: .35)),
                  const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.6, 1], colors: [Colors.transparent, FrColors.paper])))),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(children: [
                        IconCircle(Icons.arrow_back_rounded, dark: true, onTap: () => Navigator.pop(context)),
                        const Spacer(),
                        if (mine) IconCircle(Icons.edit_rounded, dark: true, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ManageStory(book: book)))),
                        if (mine) const SizedBox(width: 10),
                        IconCircle(s.inLibrary(book) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined, dark: true, onTap: () {
                          s.toggleLibrary(book);
                          toast(context, s.inLibrary(book) ? 'Saved to your library' : 'Removed from your library');
                        }),
                        const SizedBox(width: 10),
                        IconCircle(Icons.ios_share_rounded, dark: true, onTap: () {
                          final link = 'https://fictivaread.com/book/?id=${Uri.encodeQueryComponent(book.id)}';
                          Share.share('Read "${book.title}" by ${book.author} on Fictiva Read:\n$link', subject: book.title);
                        }),
                      ]),
                    ),
                  ),
                  Center(child: Padding(padding: const EdgeInsets.only(top: 56), child: Cover.book(book, width: 170))),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(book.title, style: FrText.display(size: 32)),
                  const SizedBox(height: 14),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openAuthor(context, book.author),
                    child: Row(children: [
                      Avatar(book.author, size: 42),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(book.author, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w800)), Text('${compact(s.followersOf(book.author))} followers', style: FrText.body(size: 11.5))])),
                      if (!mine) FollowPill(book.author),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  FrCard(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      _stat(book.rating == 0 ? 'New' : book.rating.toStringAsFixed(1), 'Rating'),
                      _stat(compact(book.reads), 'Views'),
                      _stat('${book.chapters}', 'Chapters'),
                      _stat(book.status, 'Status'),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [MonoBadge(book), const SizedBox(width: 10), Expanded(child: Text(_rule, style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w600)))]),
                  ),
                  if (book.mono == Monetisation.coins && !mine && s.nextLocked(book) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: FrCard(
                        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                        child: Row(children: [
                          const Icon(Icons.lock_clock_outlined, color: FrColors.plum),
                          const SizedBox(width: 10),
                          Expanded(child: Text(s.waitReadyAt(book) == null ? 'Wait For Free: Chapter ${s.nextLocked(book)} is ready to open free.' : 'Wait For Free: next free chapter in ${s.waitReadyAt(book)!.difference(DateTime.now()).inHours + 1}h.', style: FrText.body(size: 12.5, color: FrColors.text))),
                          if (s.waitReadyAt(book) == null)
                            TextButton(
                              onPressed: () async {
                                if (!gate(context)) return;
                                final ch = s.nextLocked(book);
                                final err = await s.waitFree(book);
                                if (context.mounted) toast(context, err ?? 'Chapter $ch unlocked for free');
                              },
                              child: const Text('Unlock'),
                            ),
                        ]),
                      ),
                    ),
                  if (book.mono == Monetisation.tier && s.tierActive(book))
                    Padding(padding: const EdgeInsets.only(top: 8), child: Text('Subscribed until ${_d(s.tierUntil[book.id]!)}', style: FrText.body(size: 12.5, color: const Color(0xFF12724A), weight: FontWeight.w700))),
                  const SizedBox(height: 24),
                  Text('About', style: FrText.display(size: 22)),
                  const SizedBox(height: 8),
                  Text(book.blurb, style: FrText.body(size: 14.5, color: FrColors.ink, height: 1.6)),
                  const SizedBox(height: 14),
                  Align(alignment: Alignment.centerLeft, child: AgeBadge(book.ageRating)),
                  if (book.warnings.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Content: ${book.warnings.join(', ')}', style: FrText.body(size: 12))),
                  const SizedBox(height: 10),
                  if (book.authorId != 'me') SupportBar(book: book),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [for (final t in [book.genre, ...book.tags]) Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: FrColors.line)), child: Text(t, style: FrText.body(size: 12, color: FrColors.ink, weight: FontWeight.w700)))]),
                  const SizedBox(height: 28),
                  Text('Chapters', style: FrText.display(size: 22)),
                  const SizedBox(height: 4),
                ]),
              ),
            ),
            SliverList.builder(
              itemCount: shown,
              itemBuilder: (_, i) {
                final ch = i + 1;
                final open = s.canRead(book, ch);
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  onTap: () => _read(ch),
                  leading: Text(ch.toString().padLeft(2, '0'), style: FrText.display(size: 20, color: ch <= p ? FrColors.plum : const Color(0xFFCFC6D4))),
                  title: Text(book.chapterTitles[ch] ?? 'Chapter $ch', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w700)),
                  subtitle: book.chapterTitles[ch] == null ? null : Text('Chapter $ch', style: FrText.body(size: 11.5)),
                  trailing: open
                      ? Icon(ch <= p ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: ch <= p ? FrColors.plum : FrColors.muted, size: ch <= p ? 19 : 24)
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          if (book.mono == Monetisation.coins) Text('${book.coinPrice}', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
                          const SizedBox(width: 4),
                          const Icon(Icons.lock_rounded, size: 17, color: FrColors.ink),
                        ]),
                );
              },
            ),
            if (shown < book.chapters)
              SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 0), child: PillButton(label: 'Show all ${book.chapters} chapters', style: PillStyle.outline, onPressed: () => setState(() => _allChapters = true)))),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('Reviews', style: FrText.display(size: 22))),
                    if (!mine) GestureDetector(onTap: _writeReview, child: Text(_reviews.any((r) => r.mine) ? 'Edit yours' : 'Write a review', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800))),
                  ]),
                  const SizedBox(height: 10),
                  if (_reviews.isEmpty)
                    FrCard(child: Row(children: [const Icon(Icons.rate_review_outlined, color: FrColors.muted), const SizedBox(width: 12), Expanded(child: Text(mine ? 'No reviews yet. They appear here as readers rate your story.' : 'No reviews yet. Be the first to say what you think.', style: FrText.body(size: 13)))])),
                  for (final r in _reviews)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FrCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [Avatar(r.author, size: 34), const SizedBox(width: 10), Expanded(child: Text(r.author, style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w800))), Stars(r.rating, size: 15)]),
                          if (r.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(r.body, style: FrText.body(size: 13.5, color: FrColors.ink, height: 1.5))),
                          if (r.reply != null) Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(12)), child: Text('Author reply: ${r.reply}', style: FrText.body(size: 12.5, color: FrColors.ink))),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ]),
          bottomSheet: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: const BoxDecoration(color: FrColors.paper, border: Border(top: BorderSide(color: FrColors.line))),
            child: SafeArea(top: false, child: PillButton(label: p == 0 ? 'Start reading' : 'Continue · Chapter $p', icon: Icons.menu_book_rounded, onPressed: book.chapters < 1 ? null : () => _read(p == 0 ? 1 : p))),
          ),
        );
      },
    );
  }

  void _writeReview() {
    if (!gate(context)) return;
    final mineR = _reviews.where((r) => r.mine);
    var stars = mineR.isEmpty ? 5 : mineR.first.rating;
    final c = TextEditingController(text: mineR.isEmpty ? '' : mineR.first.body);
    var busy = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.of(ctx).viewInsets.bottom + 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Rate this story', style: FrText.display(size: 24)),
            const SizedBox(height: 14),
            Center(child: Stars(stars, size: 40, onTap: (v) => set(() => stars = v))),
            const SizedBox(height: 16),
            TextField(controller: c, maxLines: 4, maxLength: 1000, decoration: const InputDecoration(hintText: 'What did you love? What kept you reading?')),
            const SizedBox(height: 8),
            PillButton(
              label: 'Post review',
              loading: busy,
              onPressed: () async {
                set(() => busy = true);
                final err = await _s.review(book, stars, c.text.trim());
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                toast(context, err ?? 'Thanks for your review');
                if (err == null) {
                  if (AppState.online && !_s.guest) {
                    _loadInfo();
                  } else {
                    setState(() => _reviews = List.of(_s.localReviews[book.id] ?? []));
                  }
                }
              },
            ),
          ]),
        ),
      ),
    );
  }

  static String _d(DateTime d) => '${d.day}/${d.month}/${d.year}';
  Widget _stat(String v, String l) => Column(children: [Text(v, style: FrText.display(size: 21)), const SizedBox(height: 2), Text(l, style: FrText.body(size: 11.5))]);
}
