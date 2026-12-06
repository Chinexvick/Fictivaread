import 'dart:async';
import 'package:flutter/material.dart';
import '../growth/growth.dart';
import '../../core/ads.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/images.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/fr_logo.dart';
import '../../data/models.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import '../auth/login_screen.dart';
import '../profile/extras.dart';
import '../profile/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../reader/reader_screen.dart';
import '../author/author_profile.dart';
import 'search_screen.dart';
import 'streak_card.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _s = AppState.I;
  final _banner = PageController();
  Timer? _auto;
  int _tab = 0, _slide = 0, _slides = 1;
  static final _tabs = ['Discover', 'New Releases', 'Fan Fiction', ...genres.skip(1)];

  @override
  void initState() {
    super.initState();
    _auto = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_banner.hasClients || _tab != 0) return;
      _banner.animateToPage((_slide + 1) % _slides, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _banner.dispose();
    super.dispose();
  }

  void _go(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  List<Book> _pick(bool Function(Book) f, {int Function(Book a, Book b)? sort, int n = 12}) {
    final l = _s.books.where((b) => !b.isShort).where(f).toList();
    if (sort != null) l.sort(sort);
    return l.take(n).toList();
  }

  static const _slotKey = {
    'Featured Stories': 'featured', 'Trending Now': 'trending', 'Best of All': 'best', "Editor's Picks": 'editors', 'New Releases': 'new', 'Popular This Week': 'popular',
    "Readers' Favourites": 'favourites', 'Completed Stories': 'completed', 'Rising Stars': 'rising', 'Hidden Gems': 'gems', 'Freshly Discovered': 'freshly', 'Most Read': 'mostread',
    'Exclusive Stories': 'exclusive', 'Debut Stories': 'debut', "This Week's Challenge": 'challenge',
  };

  /// Stories the editors ticked for a section come first, then the usual picks.
  List<Book> _slotted(String title, List<Book> items) {
    final k = _slotKey[title];
    if (k == null) return items;
    final ticked = _s.books.where((b) => b.slots.contains(k)).toList()..sort((a, b) => b.reads.compareTo(a.reads));
    if (ticked.isEmpty) return items;
    return [...ticked, ...items.where((b) => !ticked.contains(b))].take(12).toList();
  }

  Widget _shelf(String title, IconData icon, List<Book> items0, {bool ranked = false}) {
    final items = _slotted(title, items0);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title, icon: icon, books: items),
      SizedBox(
        height: 226,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => BookCard(items[i], rank: ranked ? i + 1 : null),
        ),
      ),
    ]);
  }

  /// Numbered rows in swipeable columns of four.
  Widget _numbered(String title, IconData icon, List<Book> items0) {
    final items = _slotted(title, items0);
    if (items.isEmpty) return const SizedBox.shrink();
    final pages = (items.length / 4).ceil();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title, icon: icon, books: items),
      SizedBox(
        height: 4 * 84.0,
        child: PageView.builder(
          controller: PageController(viewportFraction: .86),
          padEnds: false,
          itemCount: pages,
          itemBuilder: (_, p) => Column(children: [
            for (var i = p * 4; i < p * 4 + 4 && i < items.length; i++)
              InkWell(
                onTap: () => openBook(context, items[i]),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                  child: Row(children: [
                    Stack(children: [
                      Cover.book(items[i], width: 52, shadow: false),
                      Positioned(left: 0, top: 0, child: Container(width: 19, height: 19, alignment: Alignment.center, decoration: BoxDecoration(color: i < 3 ? FrColors.orchid : Colors.black54, borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomRight: Radius.circular(8))), child: Text('${i + 1}', style: FrText.body(size: 10.5, color: Colors.white, weight: FontWeight.w800)))),
                    ]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(items[i].title, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600, height: 1.2)),
                        const SizedBox(height: 5),
                        Row(children: [
                          if (items[i].exclusive) Container(margin: const EdgeInsets.only(right: 8), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFFFF0D2), borderRadius: BorderRadius.circular(6)), child: Text('Exclusive', style: FrText.body(size: 10.5, color: const Color(0xFF9A5B00), weight: FontWeight.w700))) else Flexible(child: Text(items[i].genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11.5, color: FrColors.orchid))),
                          const Spacer(),
                          Text('${compact(items[i].reads)} Views', style: FrText.body(size: 11.5)),
                        ]),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    ]);
  }

  Widget _authors(String title, IconData icon, List<String> names, {String Function(String)? sub}) {
    if (names.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title, icon: icon),
      SizedBox(
        height: 132,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: names.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => openAuthor(context, names[i]),
            child: SizedBox(
              width: 86,
              child: Column(children: [
                Avatar(names[i], size: 70, ring: true),
                const SizedBox(height: 7),
                Text(names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12, color: FrColors.text, weight: FontWeight.w600)),
                Text(sub?.call(names[i]) ?? '${compact(_s.followersOf(names[i]))} followers', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 10.5)),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) => Scaffold(
        body: Column(children: [
          _header(),
          Expanded(
            child: RefreshIndicator(
              color: FrColors.plum,
              onRefresh: _s.refresh,
              child: _tab == 0
                  ? _home()
                  : _tab == 1
                      ? _list(_pick((b) => true, sort: (a, b) => b.created.compareTo(a.created), n: 60))
                      : _tab == 2
                          ? _list(_s.books.where((b) => b.fanfiction).toList()..sort((a, b) => b.created.compareTo(a.created)))
                          : _list(_s.books.where((b) => b.genre == _tabs[_tab] && !b.fanfiction).toList()),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header() => Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FrColors.plumDeep, FrColors.plum, Color(0xFF9A1C4B)])),
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
              child: Row(children: [
                const FrLogo(size: 20, color: Colors.white),
                const Spacer(),
                GestureDetector(
                  onTap: () => _go(const VipScreen()),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(30), border: Border.all(color: FrColors.gold)),
                    child: Row(children: [const Icon(Icons.workspace_premium_rounded, color: FrColors.gold, size: 16), const SizedBox(width: 4), Text('VIP', style: FrText.body(size: 12.5, color: FrColors.gold, weight: FontWeight.w700))]),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => _go(const NotificationsScreen()),
                  child: Stack(clipBehavior: Clip.none, children: [
                    const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 27),
                    if (_s.unread > 0) Positioned(right: -3, top: -3, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Color(0xFFE5234F), shape: BoxShape.circle), child: Text('${_s.unread > 9 ? '9+' : _s.unread}', style: FrText.body(size: 9, color: Colors.white, weight: FontWeight.w800, height: 1)))),
                  ]),
                ),
                const SizedBox(width: 12),
                GestureDetector(onTap: () => _go(_s.guest && AppState.online ? const LoginScreen() : const EditProfileScreen()), child: Avatar(_s.guest ? 'Guest' : _s.name, size: 36)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _go(const SearchScreen()),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: const Color(0xFFFDEAF0), borderRadius: BorderRadius.circular(30)),
                      child: Row(children: [const Icon(Icons.search_rounded, color: FrColors.plum, size: 21), const SizedBox(width: 8), Expanded(child: Text('Search for books, authors, or genres...', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 13, color: FrColors.muted)))]),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => _go(const RewardsScreen()),
                  child: Stack(clipBehavior: Clip.none, children: [
                    const Icon(Icons.card_giftcard_rounded, color: FrColors.gold, size: 28),
                    if (!_s.checkedIn) Positioned(right: -8, top: -6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFE5234F), borderRadius: BorderRadius.circular(10)), child: Text('+${(3 + _s.streak).clamp(3, 10)}', style: FrText.body(size: 9, color: Colors.white, weight: FontWeight.w800, height: 1)))),
                  ]),
                ),
                const SizedBox(width: 6),
              ]),
            ),
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: _tabs.length,
                itemBuilder: (_, i) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _tab = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(_tabs[i], style: FrText.body(size: _tab == i ? 15 : 14, color: _tab == i ? Colors.white : Colors.white70, weight: _tab == i ? FontWeight.w700 : FontWeight.w500)),
                      const SizedBox(height: 4),
                      AnimatedContainer(duration: const Duration(milliseconds: 200), width: _tab == i ? 22 : 0, height: 3, decoration: BoxDecoration(color: FrColors.gold, borderRadius: BorderRadius.circular(3))),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _list(List<Book> items) => items.isEmpty
      ? ListView(children: const [EmptyState(Icons.auto_stories_outlined, 'New stories are on the way', 'No story in this category yet. Check back soon or be the first to publish one.')])
      : ListView.builder(padding: const EdgeInsets.only(top: 10, bottom: 30), itemCount: adItemCount(items.length), itemBuilder: (_, p) => adRow(p, (i) => BookRow(items[i])));

  Widget _home() {
    final now = DateTime.now();
    int byReads(Book a, Book b) => b.reads.compareTo(a.reads);
    int byNew(Book a, Book b) => b.created.compareTo(a.created);
    final featured = _pick((b) => b.featured, sort: byReads, n: 3);
    _slides = 1 + featured.length;
    // Authors and their totals, for the author visibility sections.
    final stats = <String, (int reads, int books, DateTime first)>{};
    for (final b in _s.books) {
      final o = stats[b.author];
      stats[b.author] = ((o?.$1 ?? 0) + b.reads, (o?.$2 ?? 0) + 1, o == null || b.created.isBefore(o.$3) ? b.created : o.$3);
    }
    final authors = stats.keys.toList();
    List<String> au(int Function(String a, String b) c, [bool Function(String)? f]) => ((f == null ? authors.toList() : authors.where(f).toList())..sort(c)).take(10).toList();
    final current = _s.progress.entries.where((e) => _s.books.any((b) => b.id == e.key)).map((e) => _s.books.firstWhere((b) => b.id == e.key)).toList()..sort((a, b) => (_s.viewedAt[b.id] ?? now).compareTo(_s.viewedAt[a.id] ?? now));
    final readGenres = current.map((b) => b.genre).toSet();
    final almost = current.where((b) => b.chapters > 3 && _s.progress[b.id]! / b.chapters >= .7).toList();
    final ofWeek = au((a, b) => (stats[b]!.$1 / stats[b]!.$2).compareTo(stats[a]!.$1 / stats[a]!.$2));
    final challenge = _pick((b) => b.genre == 'Revenge' || b.genre == 'Mystery' || b.genre == 'Thriller', sort: byReads, n: 5);
    final _sb = [for (final x in (_s.cfg['banners'] as List? ?? const []).take(5)) Map<String, dynamic>.from(x as Map)];
    final _bn = _sb.isNotEmpty ? _sb.length : (1 + featured.length).clamp(1, 5).toInt();
    _slides = _bn;
    return ListView(padding: const EdgeInsets.only(bottom: 30), children: withAds([
      const SizedBox(height: 12),
      SizedBox(
        height: 176,
        child: PageView.builder(
          controller: _banner,
          itemCount: _bn,
          onPageChanged: (i) => setState(() => _slide = i),
          itemBuilder: (_, i) => _sb.isNotEmpty ? ServerBanner(_sb[i]) : _Banner(book: i == 0 ? null : featured[i - 1], index: i, count: _bn),
        ),
      ),
      if (_bn > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _bn; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _slide ? 22 : 6,
                  height: 6,
                  decoration: BoxDecoration(color: i == _slide ? FrColors.plum : FrColors.plum.withOpacity(.25), borderRadius: BorderRadius.circular(3)),
                ),
            ],
          ),
        ),
      if (current.isNotEmpty) _continue(current.first),
      const StreakCard(),
      _SpecialDiscovery(
        cards: [
          (Icons.favorite_rounded, 'Because You Read', 'Stories picked from what you love', 'Explore', () => _go(BookListScreen(title: 'Because You Read', books: _pick((b) => readGenres.isEmpty || readGenres.contains(b.genre), sort: byReads, n: 40)))),
          (Icons.person_search_rounded, 'Authors You Should Know', 'Voices worth following', 'Find Authors', () => _go(_AuthorsList(authors: au((a, b) => stats[b]!.$2.compareTo(stats[a]!.$2)), stats: {for (final e in stats.entries) e.key: e.value.$1}))),
          (Icons.explore_rounded, 'Freshly Discovered', 'Brand new stories', 'Discover', () => _go(BookListScreen(title: 'Freshly Discovered', books: _pick((b) => true, sort: byNew, n: 40)))),
          (Icons.flag_rounded, 'Almost Finished?', 'Pick up where you stopped', 'Continue', () => current.isEmpty ? _go(BookListScreen(title: 'Start reading', books: _pick((b) => true, sort: byReads, n: 40))) : _go(BookListScreen(title: 'Continue reading', books: current))),
          (Icons.bolt_rounded, 'Short Reads', 'Finish in one sitting', 'Read Now', () => _go(BookListScreen(title: 'Short Reads', books: (_s.books.where((b) => b.isShort || b.chapters <= 20).toList()..sort(byReads))))),
          (Icons.menu_book_rounded, 'Long Reads', 'Get lost in a big story', 'Dive In', () => _go(BookListScreen(title: 'Long Reads', books: _pick((b) => b.chapters >= 45, sort: (a, b) => b.chapters.compareTo(a.chapters), n: 40)))),
          (Icons.how_to_vote_rounded, "Reader's Choice", 'Vote for your favourites', 'Vote Now', () => _go(BookListScreen(title: "Reader's Choice", books: _pick((b) => b.rating >= 4.4, sort: (a, b) => (b.saves * 50 + b.rating * b.reads / 100000).compareTo(a.saves * 50 + a.rating * a.reads / 100000), n: 40)))),
          (Icons.emoji_events_rounded, "This Week's Challenge", 'Read, review and win', 'Join Now', () => _go(BookListScreen(title: "This Week's Challenge", books: challenge))),
        ],
      ),
      _shelf('Featured Stories', Icons.auto_awesome_rounded, _pick((b) => b.featured, sort: byReads)),
      _numbered('Trending Now', Icons.local_fire_department_rounded, _pick((b) => true, sort: (a, b) => (b.reads / (now.difference(b.created).inDays + 7)).compareTo(a.reads / (now.difference(a.created).inDays + 7)))),
      _shelf('Best of All', Icons.military_tech_rounded, _pick((b) => b.rating >= 4.6, sort: (a, b) => (b.reads * b.rating).compareTo(a.reads * a.rating))),
      _shelf('Editor\'s Picks', Icons.star_rounded, _pick((b) => b.editorsPick, sort: byReads)),
      if (readGenres.isNotEmpty) _shelf('Because You Read ${current.first.title}', Icons.favorite_rounded, _pick((b) => readGenres.contains(b.genre) && !_s.progress.containsKey(b.id), sort: byReads)),
      if (_s.favGenres.isNotEmpty) _shelf('Made For You', Icons.interests_rounded, _pick((b) => _s.favGenres.contains(b.genre) && !_s.progress.containsKey(b.id), sort: byReads)),
      _shelf('New Releases', Icons.fiber_new_rounded, _pick((b) => true, sort: byNew)),
      _shelf('Recently Updated', Icons.update_rounded, _pick((b) => b.status != 'Completed', sort: (a, b) => b.updated.compareTo(a.updated))),
      _numbered('Popular This Week', Icons.trending_up_rounded, _pick((b) => now.difference(b.updated).inDays <= 14, sort: byReads)),
      _shelf('Readers\' Favourites', Icons.bookmark_rounded, _pick((b) => true, sort: (a, b) => (b.saves * 1000 + b.rating * 100).compareTo(a.saves * 1000 + a.rating * 100))),
      if (almost.isNotEmpty) _shelf('Almost Finished? Read These Next', Icons.flag_rounded, _pick((b) => almost.any((x) => x.genre == b.genre || x.author == b.author) && !_s.progress.containsKey(b.id), sort: byReads)),
      if (ofWeek.isNotEmpty) _authorOfWeek(ofWeek.first, stats[ofWeek.first]!),
      _shelf('Completed Stories', Icons.done_all_rounded, _pick((b) => b.status == 'Completed', sort: byReads)),
      _shelf('Rising Stars', Icons.rocket_launch_rounded, _pick((b) => now.difference(b.created).inDays <= 45 && b.reads < 1500000, sort: byReads)),
      _shelf('Hidden Gems', Icons.diamond_rounded, _pick((b) => b.rating >= 4.4 && b.reads < 700000, sort: (a, b) => b.rating.compareTo(a.rating))),
      _authors('New Authors Spotlight', Icons.wb_sunny_rounded, au((a, b) => stats[b]!.$3.compareTo(stats[a]!.$3)), sub: (a) => '${stats[a]!.$2} stor${stats[a]!.$2 == 1 ? 'y' : 'ies'}'),
      _shelf('Freshly Discovered', Icons.explore_rounded, _pick((b) => now.difference(b.created).inDays <= 30, sort: (a, b) => a.reads.compareTo(b.reads))),
      _shelf('Short Reads', Icons.bolt_rounded, (_s.books.where((b) => b.isShort || b.chapters <= 20).toList()..sort(byReads)).take(12).toList()),
      _shelf('Long Reads', Icons.menu_book_rounded, _pick((b) => b.chapters >= 45, sort: (a, b) => b.chapters.compareTo(a.chapters))),
      _numbered('Most Read', Icons.visibility_rounded, _pick((b) => true, sort: byReads)),
      _shelf('Top Rated', Icons.grade_rounded, _pick((b) => b.rating > 0, sort: (a, b) => b.rating.compareTo(a.rating)), ranked: true),
      _shelf('Readers\' Choice', Icons.how_to_vote_rounded, _pick((b) => b.rating >= 4.6, sort: (a, b) => (b.saves * 50 + b.rating * b.reads / 100000).compareTo(a.saves * 50 + a.rating * a.reads / 100000))),
      _shelf('Exclusive Stories', Icons.verified_rounded, _pick((b) => b.exclusive, sort: byReads)),
      _shelf('Fan Fiction', Icons.auto_stories_rounded, _pick((b) => b.fanfiction, sort: byNew)),
      if (challenge.isNotEmpty) _challenge(challenge),
      _shelf('Debut Stories', Icons.emoji_objects_rounded, _pick((b) => stats[b.author]!.$2 == 1, sort: byNew)),
      _authors('Underrated Authors', Icons.volunteer_activism_rounded, au((a, b) => stats[a]!.$1.compareTo(stats[b]!.$1), (a) => _s.books.any((b) => b.author == a && b.rating >= 4.4)), sub: (a) => '${compact(stats[a]!.$1)} reads'),
      _authors('Rising Authors', Icons.show_chart_rounded, au((a, b) => stats[b]!.$1.compareTo(stats[a]!.$1), (a) => now.difference(stats[a]!.$3).inDays <= 60), sub: (a) => '${compact(stats[a]!.$1)} reads'),
      _authors('Most Followed Authors', Icons.groups_rounded, au((a, b) => (_s.followersOf(b) * 1000000 + stats[b]!.$1).compareTo(_s.followersOf(a) * 1000000 + stats[a]!.$1))),
      _authors('Authors You Should Know', Icons.person_search_rounded, au((a, b) => stats[b]!.$2.compareTo(stats[a]!.$2), (a) => !_s.following.contains(a)), sub: (a) => '${stats[a]!.$2} stor${stats[a]!.$2 == 1 ? 'y' : 'ies'}'),
      const SurpriseCard(),
      const FrFooter(),
    ]));
  }

  Widget _continue(Book b) {
    final ch = _s.progress[b.id]!;
    final pct = b.chapters == 0 ? 0.0 : (ch / b.chapters).clamp(0.0, 1.0);
    return FrCard(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(12),
      onTap: () => openBook(context, b),
      child: Row(children: [
        Cover.book(b, width: 54, shadow: false),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.menu_book_rounded, size: 14, color: FrColors.plum), Text('  Continue Reading', style: FrText.body(size: 11, color: FrColors.plum, weight: FontWeight.w600))]),
            const SizedBox(height: 2),
            Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 16.5)),
            Text('Chapter $ch · ${(pct * 100).round()}% completed', style: FrText.body(size: 11.5)),
            const SizedBox(height: 7),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: pct, minHeight: 6, backgroundColor: FrColors.chip, color: FrColors.plum)),
          ]),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () => _go(ReaderScreen(book: b, chapter: ch)),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), decoration: BoxDecoration(color: FrColors.ink, borderRadius: BorderRadius.circular(30)), child: Row(children: [const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 17), Text(' Continue', style: FrText.body(size: 12, color: Colors.white, weight: FontWeight.w600))])),
        ),
      ]),
    );
  }

  Widget _authorOfWeek(String a, (int, int, DateTime) st) => GestureDetector(
        onTap: () => openAuthor(context, a),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 26, 16, 0),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FrColors.plumDeep, FrColors.plum])),
          child: Row(children: [
            Avatar(a, size: 74, ring: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.emoji_events_rounded, color: FrColors.gold, size: 15), Text('  AUTHOR OF THE WEEK', style: FrText.body(size: 10.5, color: FrColors.gold, weight: FontWeight.w700).copyWith(letterSpacing: 1.2))]),
                const SizedBox(height: 4),
                Text(a, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 22, color: Colors.white)),
                Text('${st.$2} stor${st.$2 == 1 ? 'y' : 'ies'} · ${compact(st.$1)} views', style: FrText.body(size: 12, color: Colors.white70)),
              ]),
            ),
            FollowPill(a),
          ]),
        ),
      );

  Widget _challenge(List<Book> items) => Container(
        margin: const EdgeInsets.fromLTRB(16, 26, 16, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFFFF4DC), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFF3DCA6))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.flag_circle_rounded, color: Color(0xFFB36B00)), Text('  THIS WEEK\'S CHALLENGE', style: FrText.body(size: 11, color: const Color(0xFFB36B00), weight: FontWeight.w700).copyWith(letterSpacing: 1.1))]),
          const SizedBox(height: 6),
          Text('Twists and Payback', style: FrText.display(size: 22)),
          Text('Start ${items.length} stories from this list before Sunday. ${items.where((b) => _s.progress.containsKey(b.id)).length} of ${items.length} started.', style: FrText.body(size: 12.5, color: FrColors.text)),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: items.where((b) => _s.progress.containsKey(b.id)).length / items.length, minHeight: 7, backgroundColor: Colors.white, color: const Color(0xFFE59B1C))),
          const SizedBox(height: 14),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => openBook(context, items[i]),
                child: Stack(children: [
                  Cover.book(items[i], width: 64, shadow: false),
                  if (_s.progress.containsKey(items[i].id)) const Positioned(right: 3, top: 3, child: CircleAvatar(radius: 9, backgroundColor: Color(0xFF12724A), child: Icon(Icons.check_rounded, size: 13, color: Colors.white))),
                ]),
              ),
            ),
          ),
        ]),
      );
}

class _Banner extends StatelessWidget {
  const _Banner({required this.book, required this.index, required this.count});
  final Book? book;
  final int index, count;
  @override
  Widget build(BuildContext context) {
    final b = book;
    return GestureDetector(
      onTap: b == null ? null : () => openBook(context, b),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: FrColors.plumDeep),
        child: Stack(fit: StackFit.expand, children: [
          Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .62, heightFactor: 1, child: b == null ? Image.asset('assets/img/cover_b4.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -.5), cacheWidth: 700) : Image(image: coverImage(b, width: 700), fit: BoxFit.cover, alignment: const Alignment(0, -.4)))),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(stops: [.34, .78, 1], colors: [FrColors.plumDeep, Color(0xAA7A1238), Color(0x227A1238)]))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 150, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (b != null) Text(b.exclusive ? 'EXCLUSIVE' : 'FEATURED', style: FrText.body(size: 10, color: FrColors.gold, weight: FontWeight.w700).copyWith(letterSpacing: 1.4)),
              Text(b?.title ?? 'Enter a world of endless stories.', maxLines: 3, overflow: TextOverflow.ellipsis, style: GoogleFonts.playfairDisplay(fontSize: b == null ? 23 : 21, height: 1.12, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 5),
              Text(b == null ? 'Romance • Fantasy • Mystery' : '${b.genre} • ${compact(b.reads)} reads', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12, color: const Color(0xFFF7C6D6))),
              const SizedBox(height: 10),
              Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), decoration: BoxDecoration(color: const Color(0xFFFDD9E4), borderRadius: BorderRadius.circular(30)), child: Text('Start Reading →', style: FrText.body(size: 12, color: FrColors.ink, weight: FontWeight.w600))),
            ]),
          ),
          Positioned(bottom: 10, left: 0, right: 0, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 0; i < count; i++) Container(width: 7, height: 7, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: i == index ? Colors.white : Colors.white38, shape: BoxShape.circle))])),
        ]),
      ),
    );
  }
}


class _SpecialDiscovery extends StatelessWidget {
  const _SpecialDiscovery({required this.cards});
  final List<(IconData, String, String, String, VoidCallback)> cards;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Row(children: [const Icon(Icons.auto_awesome_rounded, size: 20, color: FrColors.gold), const SizedBox(width: 8), Text('Special Discovery Features', style: FrText.display(size: 21))]),
        ),
        SizedBox(
          height: 172,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final c = cards[i];
              return GestureDetector(
                onTap: c.$5,
                child: Container(
                  width: 156,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: i.isEven ? const [FrColors.plum, FrColors.plumDeep] : const [FrColors.orchid, FrColors.plum]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), shape: BoxShape.circle), child: Icon(c.$1, size: 19, color: FrColors.gold)),
                    const SizedBox(height: 10),
                    Text(c.$2, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.display(size: 16.5, color: Colors.white).copyWith(height: 1.1)),
                    const SizedBox(height: 3),
                    Text(c.$3, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 10.5, color: Colors.white70, height: 1.3)),
                    const Spacer(),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(c.$4, style: FrText.body(size: 11.5, color: FrColors.ink, weight: FontWeight.w800)), const SizedBox(width: 3), const Icon(Icons.arrow_forward_rounded, size: 13, color: FrColors.ink)])),
                  ]),
                ),
              );
            },
          ),
        ),
      ]);
}

class _AuthorsList extends StatelessWidget {
  const _AuthorsList({required this.authors, required this.stats});
  final List<String> authors;
  final Map<String, int> stats;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 30), children: [
            Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Authors You Should Know', style: FrText.display(size: 24)))]),
            const SizedBox(height: 14),
            for (final a in authors)
              FrCard(
                margin: const EdgeInsets.only(bottom: 8),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AuthorProfile(name: a))),
                child: Row(children: [CircleAvatar(backgroundColor: FrColors.chip, child: Text(a.isEmpty ? '?' : a[0].toUpperCase(), style: FrText.display(size: 18))), const SizedBox(width: 12), Expanded(child: Text(a, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w800))), Text('${compact(stats[a] ?? 0)} reads', style: FrText.body(size: 12))]),
              ),
          ]),
        ),
      );
}

/// Brand footer shown at the bottom of Discover.
class FrFooter extends StatelessWidget {
  const FrFooter({super.key});
  @override
  Widget build(BuildContext context) {
    void info(String t, String body) => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => Padding(padding: const EdgeInsets.fromLTRB(22, 4, 22, 30), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: FrText.display(size: 24)), const SizedBox(height: 10), Text(body, style: FrText.body(size: 13.5, color: FrColors.ink))])));
    Widget link(String t, VoidCallback f) => GestureDetector(onTap: f, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: Text(t, style: FrText.body(size: 11.5, color: FrColors.ink, weight: FontWeight.w700))));
    Widget social(Widget icon, String name) => GestureDetector(onTap: () => toast(context, 'Fictiva Read on $name'), child: Container(width: 38, height: 38, margin: const EdgeInsets.symmetric(horizontal: 5), decoration: const BoxDecoration(color: FrColors.ink, shape: BoxShape.circle), child: Center(child: icon)));
    TextStyle g() => FrText.body(size: 14, color: Colors.white, weight: FontWeight.w800);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 26, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
      decoration: BoxDecoration(color: FrColors.blush, borderRadius: BorderRadius.circular(28)),
      child: Column(children: [
        Image.asset('assets/logo/full_wine.png', height: 58),
        const SizedBox(height: 8),
        Text('Read. Engage. Belong.', style: FrText.display(size: 18)),
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.center, children: [
          link('About Us', () => info('About Us', 'Fictiva Read is a home for readers and authors. Discover new stories, support the writers you love, and share your own work with the world.')),
          link('Content Guidelines', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuidelinesScreen()))),
          link('Help & Support', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SupportScreen()))),
          link('Terms of Service', () => info('Terms of Service', 'By using Fictiva Read you agree to read and write responsibly, respect other members and only publish work you own. Stories are published after editorial approval.')),
          link('Privacy Policy', () => info('Privacy Policy', 'We collect only what we need to run your account. Author identity documents are stored privately and seen only by authorised administrators. We never sell your data.')),
        ]),
        const SizedBox(height: 10),
        const SocialRow(),
        const SizedBox(height: 14),
        Text('© 2026 Fictiva Read', style: FrText.body(size: 10.5)),
      ]),
    );
  }
}
