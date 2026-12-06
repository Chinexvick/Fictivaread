import 'package:flutter/material.dart';
import '../../core/images.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import 'search_screen.dart';

/// Short stories: complete reads you can finish in one sitting.
class ShortScreen extends StatefulWidget {
  const ShortScreen({super.key});
  @override
  State<ShortScreen> createState() => _ShortScreenState();
}

class _ShortScreenState extends State<ShortScreen> {
  int _tab = 0, _rank = 0;
  static const _tabs = ['Home', 'Selected', 'New Arrivals'];
  static const _ranks = ['Collection', 'Top Trending', 'Hottest New'];

  Widget _tile(Book b, {int? rank, bool big = false}) => InkWell(
        onTap: () => openBook(context, b),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Cover.book(b, width: big ? 70 : 58, shadow: false),
              Positioned(left: 0, top: 0, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: const BoxDecoration(color: FrColors.gold, borderRadius: BorderRadius.only(topLeft: Radius.circular(8), bottomRight: Radius.circular(8))), child: Text('Short', style: FrText.body(size: 9, color: FrColors.plumDeep, weight: FontWeight.w700)))),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (rank != null) Padding(padding: const EdgeInsets.only(right: 6), child: Text('$rank', style: FrText.display(size: 19, color: rank <= 3 ? FrColors.orchid : FrColors.muted))),
                  Expanded(child: Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.text, weight: FontWeight.w700))),
                ]),
                const SizedBox(height: 3),
                Text(b.blurb, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12.5, height: 1.4)),
                const SizedBox(height: 5),
                Text([b.genre, ...b.tags.take(2)].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11.5, color: const Color(0xFFB36B00))),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final all = s.books.where((b) => b.isShort).toList();
        List<Book> by(int Function(Book, Book) c) => all.toList()..sort(c);
        final trending = by((a, b) => b.reads.compareTo(a.reads));
        final newest = by((a, b) => b.created.compareTo(a.created));
        final best = by((a, b) => b.rating.compareTo(a.rating));
        final ranked = [best, trending, newest][_rank];
        final authors = {for (final b in trending) b.author}.toList();
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                  child: Container(height: 44, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: FrColors.line)), child: Row(children: [const Icon(Icons.search_rounded, color: FrColors.plum, size: 21), const SizedBox(width: 8), Text('Search short stories...', style: FrText.body(size: 13))])),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                child: Row(children: [
                  for (var i = 0; i < _tabs.length; i++)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _tab = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Column(children: [Text(_tabs[i], style: FrText.body(size: _tab == i ? 16 : 14.5, color: _tab == i ? FrColors.text : FrColors.muted, weight: _tab == i ? FontWeight.w700 : FontWeight.w500)), const SizedBox(height: 4), AnimatedContainer(duration: const Duration(milliseconds: 200), width: _tab == i ? 22 : 0, height: 3, decoration: BoxDecoration(color: FrColors.orchid, borderRadius: BorderRadius.circular(3)))]),
                      ),
                    ),
                ]),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: FrColors.plum,
                  onRefresh: s.refresh,
                  child: all.isEmpty
                      ? ListView(children: const [EmptyState(Icons.bolt_rounded, 'Shorts are coming', 'Quick, complete stories will land here.')])
                      : _tab == 1
                          ? ListView(padding: const EdgeInsets.only(top: 6, bottom: 24), children: [for (final b in best) _tile(b, big: true)])
                          : _tab == 2
                              ? ListView(padding: const EdgeInsets.only(top: 6, bottom: 24), children: [for (final b in newest) _tile(b, big: true)])
                              : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                                  Container(
                                    margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: FrColors.plum.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 6))]),
                                    child: Column(children: [
                                      Container(
                                        color: FrColors.plumDeep,
                                        child: Row(children: [
                                          for (var i = 0; i < _ranks.length; i++)
                                            Expanded(
                                              child: GestureDetector(
                                                onTap: () => setState(() => _rank = i),
                                                child: AnimatedContainer(
                                                  duration: const Duration(milliseconds: 200),
                                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(color: _rank == i ? FrColors.orchid : Colors.transparent, borderRadius: const BorderRadius.vertical(top: Radius.circular(14))),
                                                  child: Text(_ranks[i], maxLines: 1, style: FrText.body(size: _rank == i ? 14 : 13, color: Colors.white, weight: _rank == i ? FontWeight.w700 : FontWeight.w500)),
                                                ),
                                              ),
                                            ),
                                        ]),
                                      ),
                                      const SizedBox(height: 6),
                                      for (final (i, b) in ranked.take(5).indexed) _tile(b, rank: i + 1),
                                      const SizedBox(height: 8),
                                    ]),
                                  ),
                                  SectionHeader('Handpicked Shorts', icon: Icons.favorite_rounded, books: best),
                                  for (final b in best.take(3)) _tile(b, big: true),
                                  const SectionHeader('Hot Authors', icon: Icons.local_fire_department_rounded),
                                  SizedBox(
                                    height: 118,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      itemCount: authors.length,
                                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                                      itemBuilder: (_, i) => GestureDetector(onTap: () => openAuthor(context, authors[i]), child: SizedBox(width: 80, child: Column(children: [Avatar(authors[i], size: 68, ring: true), const SizedBox(height: 6), Text(authors[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11.5, color: FrColors.text, weight: FontWeight.w600))]))),
                                    ),
                                  ),
                                  SectionHeader('Fresh This Week', icon: Icons.fiber_new_rounded, books: newest),
                                  for (final b in newest.take(4)) _tile(b),
                                ]),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

