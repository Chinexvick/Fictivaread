import 'package:flutter/material.dart';
import '../../core/ads.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import 'search_screen.dart';

class RankScreen extends StatefulWidget {
  const RankScreen({super.key});
  @override
  State<RankScreen> createState() => _RankScreenState();
}

class _RankScreenState extends State<RankScreen> {
  int _side = 0;
  String _g = 'All';
  static const _sides = ['Bestsellers', 'Rising Stars', 'Completed', 'Hottest New', 'Readers\' Choice', 'Exclusive', 'Free Reads'];

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final now = DateTime.now();
        var list = s.books.where((b) => !b.isShort && (_g == 'All' || b.genre == _g)).toList();
        int reads(Book a, Book b) => b.reads.compareTo(a.reads);
        switch (_side) {
          case 0:
            list.sort(reads);
          case 1:
            list = list.where((b) => now.difference(b.created).inDays <= 60).toList()..sort(reads);
          case 2:
            list = list.where((b) => b.status == 'Completed').toList()..sort(reads);
          case 3:
            list.sort((a, b) => b.created.compareTo(a.created));
          case 4:
            list.sort((a, b) => (b.rating * 1000 + b.saves).compareTo(a.rating * 1000 + a.saves));
          case 5:
            list = list.where((b) => b.exclusive).toList()..sort(reads);
          default:
            list = list.where((b) => b.mono == Monetisation.free).toList()..sort(reads);
        }
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                  child: Container(height: 44, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: FrColors.line)), child: Row(children: [const Icon(Icons.search_rounded, color: FrColors.plum, size: 21), const SizedBox(width: 8), Text('Search...', style: FrText.body(size: 13))])),
                ),
              ),
              SizedBox(
                height: 46,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  itemCount: genres.length,
                  itemBuilder: (_, i) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _g = genres[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(genres[i] == 'All' ? 'ALL' : genres[i], style: FrText.body(size: _g == genres[i] ? 15 : 14, color: _g == genres[i] ? FrColors.text : FrColors.muted, weight: _g == genres[i] ? FontWeight.w700 : FontWeight.w500)), const SizedBox(height: 4), AnimatedContainer(duration: const Duration(milliseconds: 200), width: _g == genres[i] ? 20 : 0, height: 3, decoration: BoxDecoration(color: FrColors.orchid, borderRadius: BorderRadius.circular(3)))]),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 96,
                    child: ListView(padding: const EdgeInsets.only(top: 6), children: [
                      for (var i = 0; i < _sides.length; i++)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _side = i),
                          child: Padding(padding: const EdgeInsets.fromLTRB(12, 13, 6, 13), child: Text(_sides[i], style: FrText.body(size: 12.5, color: _side == i ? FrColors.orchid : FrColors.muted, weight: _side == i ? FontWeight.w700 : FontWeight.w500, height: 1.25))),
                        ),
                    ]),
                  ),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(18))),
                      child: list.isEmpty
                          ? ListView(children: const [EmptyState(Icons.emoji_events_outlined, 'No ranking yet', 'Stories will be ranked here as readers find them.')])
                          : ListView.builder(
                              padding: const EdgeInsets.only(top: 8, bottom: 24),
                              itemCount: adItemCount(list.length),
                              itemBuilder: (_, p) => adRow(p, (i) => BookRow(list[i], rank: i + 1)),
                            ),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}
