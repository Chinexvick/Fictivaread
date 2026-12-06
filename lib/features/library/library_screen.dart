import 'package:flutter/material.dart';
import '../../core/ads.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../discover/search_screen.dart';
import '../profile/extras.dart';
import '../reader/reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _s = AppState.I;
  int _tab = 0, _filter = 0;
  bool _editing = false;
  final _picked = <String>{};

  void _go(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  void _menu() => showModalBottomSheet(
        context: context,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (icon, label, f) in [
              (Icons.lock_clock_outlined, 'Wait For Free Chapter', () => _go(const WaitFreeScreen())),
              (Icons.language_rounded, 'Language Setting', () => _go(const LanguageScreen())),
              (Icons.history_rounded, 'Viewed', () => setState(() => _tab = 1)),
              (Icons.edit_note_rounded, 'Edit Books', () => setState(() {
                    _tab = 0;
                    _editing = true;
                    _picked.clear();
                  })),
              (_s.listMode ? Icons.grid_view_rounded : Icons.view_list_rounded, _s.listMode ? 'Grid Mode' : 'List Mode', _s.toggleListMode),
            ])
              ListTile(
                leading: Icon(icon, color: FrColors.ink),
                title: Text(label, style: FrText.body(size: 15, color: FrColors.text, weight: FontWeight.w500)),
                onTap: () {
                  Navigator.pop(ctx);
                  f();
                },
              ),
            const Divider(color: FrColors.line),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: FrText.body(size: 15, color: FrColors.orchid, weight: FontWeight.w600))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final now = DateTime.now();
        var books = (_tab == 0 ? _s.books.where(_s.inLibrary) : _s.books.where((b) => _s.progress.containsKey(b.id))).where((b) => _filter == 0 || (_filter == 2) == b.isShort).toList()..sort((a, b) => (_s.viewedAt[b.id] ?? now.subtract(const Duration(days: 999))).compareTo(_s.viewedAt[a.id] ?? now.subtract(const Duration(days: 999))) * -1);
        final recs = (_s.books.where((b) => !_s.inLibrary(b) && !b.isShort).toList()..sort((a, b) => b.reads.compareTo(a.reads))).take(6).toList();
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
                child: Row(children: [
                  for (final (i, t) in const ['Reading', 'Viewed'].indexed)
                    GestureDetector(
                      onTap: () => setState(() {
                        _tab = i;
                        _editing = false;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 22),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: FrText.display(size: _tab == i ? 24 : 20, color: _tab == i ? FrColors.text : const Color(0xFFB79AA5))), const SizedBox(height: 3), AnimatedContainer(duration: const Duration(milliseconds: 200), width: _tab == i ? 26 : 0, height: 3, decoration: BoxDecoration(color: FrColors.orchid, borderRadius: BorderRadius.circular(3)))]),
                      ),
                    ),
                  const Spacer(),
                  if (_editing)
                    TextButton(onPressed: () => setState(() => _editing = false), child: const Text('Done'))
                  else ...[
                    IconButton(onPressed: () => _go(const RewardsScreen()), icon: const Icon(Icons.card_giftcard_rounded, color: FrColors.orchid)),
                    IconButton(onPressed: _menu, icon: const Icon(Icons.menu_rounded, color: FrColors.text)),
                  ],
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Row(children: [
                  for (final (i, t) in const ['All', 'Novels', 'Shorts'].indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _filter = i),
                        child: Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8), decoration: BoxDecoration(color: _filter == i ? FrColors.chip : Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: _filter == i ? FrColors.orchid.withValues(alpha: .4) : FrColors.line)), child: Text(t, style: FrText.body(size: 13, color: _filter == i ? FrColors.orchid : FrColors.text, weight: FontWeight.w600))),
                      ),
                    ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _go(const SearchScreen()),
                      child: Container(height: 36, padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: FrColors.line)), child: Row(children: [const Icon(Icons.search_rounded, size: 18, color: FrColors.muted), Text('  Search...', style: FrText.body(size: 12.5))])),
                    ),
                  ),
                ]),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: FrColors.plum,
                  onRefresh: _s.refresh,
                  child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
                    if (books.isEmpty)
                      EmptyState(_tab == 0 ? Icons.collections_bookmark_outlined : Icons.history_rounded, _tab == 0 ? 'Your shelf is empty' : 'Nothing viewed yet', _tab == 0 ? 'Tap the bookmark on any story and it will wait for you here, with your place saved.' : 'Stories you open will be listed here so you can find them again.')
                    else if (_s.listMode)
                      ...withAds([for (final b in books) _row(b)])
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: LayoutBuilder(builder: (_, c) {
                          final w = (c.maxWidth - 24) / 3;
                          return Wrap(spacing: 12, runSpacing: 16, children: [for (final b in books) _cell(b, w)]);
                        }),
                      ),
                    if (_editing && _picked.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                        child: FilledButton(
                          onPressed: () {
                            for (final b in _s.books.where((b) => _picked.contains(b.id)).toList()) {
                              if (_s.inLibrary(b)) _s.toggleLibrary(b);
                            }
                            toast(context, '${_picked.length} removed from your library');
                            setState(() {
                              _picked.clear();
                              _editing = false;
                            });
                          },
                          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                          child: Text('Remove ${_picked.length} selected'),
                        ),
                      ),
                    if (!_editing && recs.isNotEmpty) ...[
                      SectionHeader('Recommended for you', icon: Icons.recommend_rounded, books: recs),
                      SizedBox(height: 226, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: recs.length, separatorBuilder: (_, _) => const SizedBox(width: 12), itemBuilder: (_, i) => BookCard(recs[i]))),
                    ],
                  ]),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  void _tap(Book b) {
    if (_editing) return setState(() => _picked.contains(b.id) ? _picked.remove(b.id) : _picked.add(b.id));
    final p = _s.progress[b.id];
    p == null ? openBook(context, b) : _go(ReaderScreen(book: b, chapter: p));
  }

  String _sub(Book b) {
    final p = _s.progress[b.id];
    return p == null ? 'Not started' : 'Ch $p of ${b.chapters}';
  }

  Widget _mark(Book b) => Positioned(right: 5, top: 5, child: Icon(_picked.contains(b.id) ? Icons.check_circle_rounded : Icons.circle_outlined, color: Colors.white, size: 22, shadows: const [Shadow(blurRadius: 6)]));

  Widget _cell(Book b, double w) => GestureDetector(
        onTap: () => _tap(b),
        onLongPress: () => openBook(context, b),
        child: SizedBox(
          width: w,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [Cover.book(b, width: w, shadow: false), if (_editing) _mark(b)]),
            const SizedBox(height: 7),
            Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12.5, color: FrColors.text, weight: FontWeight.w600, height: 1.25)),
            Text(_sub(b), style: FrText.body(size: 11, color: FrColors.orchid)),
          ]),
        ),
      );

  Widget _row(Book b) => InkWell(
        onTap: () => _tap(b),
        onLongPress: () => openBook(context, b),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Stack(children: [Cover.book(b, width: 58, shadow: false), if (_editing) _mark(b)]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.text, weight: FontWeight.w700)),
                Text(b.author, style: FrText.body(size: 12)),
                const SizedBox(height: 6),
                ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: b.chapters == 0 ? 0 : ((_s.progress[b.id] ?? 0) / b.chapters).clamp(0.0, 1.0), minHeight: 5, backgroundColor: FrColors.chip, color: FrColors.plum)),
                const SizedBox(height: 4),
                Text(_sub(b), style: FrText.body(size: 11, color: FrColors.orchid)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: FrColors.muted),
          ]),
        ),
      );
}
