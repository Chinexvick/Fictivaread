import 'package:flutter/material.dart';
import '../theme.dart';
import 'cover.dart';
import '../../data/models.dart';
import '../../features/discover/book_detail.dart';
import '../../features/auth/login_screen.dart';
import '../../features/author/author_profile.dart';
import '../../state/app_state.dart';

String compact(int n) => n >= 1000000 ? '${(n / 1000000).toStringAsFixed(1)}M' : n >= 1000 ? '${(n / 1000).round()}K' : '$n';

void openBook(BuildContext c, Book b) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => BookDetail(book: b)));

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onTap, this.icon, this.books});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  final IconData? icon;

  /// When set, a "See All" link opens the full list.
  final List<Book>? books;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 16, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          if (icon != null) Padding(padding: const EdgeInsets.only(right: 8), child: Icon(icon, size: 21, color: FrColors.plum)),
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 21))),
          if (books != null && books!.length > 3)
            GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookListScreen(title: title, books: books!))),
              child: Row(children: [Text('See All', style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w600)), const Icon(Icons.arrow_forward_rounded, size: 15, color: FrColors.ink)]),
            )
          else if (action != null)
            GestureDetector(onTap: onTap, child: Text(action!, style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w600))),
        ]),
      );
}

/// Full list behind a "See All" link.
class BookListScreen extends StatelessWidget {
  const BookListScreen({super.key, required this.title, required this.books, this.ranked = false});
  final String title;
  final List<Book> books;
  final bool ranked;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, style: FrText.display(size: 22)), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context))),
        body: books.isEmpty ? const EmptyState(Icons.auto_stories_outlined, 'Nothing here yet', 'Stories will appear here soon.') : ListView.builder(padding: const EdgeInsets.only(bottom: 30), itemCount: books.length, itemBuilder: (_, i) => BookRow(books[i], rank: ranked ? i + 1 : null)),
      );
}

class MonoBadge extends StatelessWidget {
  const MonoBadge(this.b, {super.key, this.onPhoto = false});
  final Book b;
  final bool onPhoto;
  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (b.mono) {
      Monetisation.free => ('FREE', const Color(0xFFDDF5E8), const Color(0xFF12724A)),
      Monetisation.coins => ('COINS', const Color(0xFFFCE7EE), FrColors.plum),
      Monetisation.tier => ('TIER', const Color(0xFFFFEBC2), const Color(0xFF8A5100)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: FrText.body(size: 9.5, color: fg, weight: FontWeight.w800)),
    );
  }
}

class RatingText extends StatelessWidget {
  const RatingText(this.b, {super.key});
  final Book b;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF2A900)),
        const SizedBox(width: 2),
        Text(b.rating == 0 ? 'New' : b.rating.toStringAsFixed(1), style: FrText.body(size: 12, color: FrColors.ink, weight: FontWeight.w800)),
      ]);
}

class BookCard extends StatelessWidget {
  const BookCard(this.b, {super.key, this.width = 112, this.rank});
  final Book b;
  final double width;
  final int? rank;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => openBook(context, b),
        child: SizedBox(
          width: width,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Cover.book(b, width: width, shadow: false),
              if (rank != null)
                Positioned(left: 0, top: 0, child: Container(width: 26, height: 26, alignment: Alignment.center, decoration: BoxDecoration(color: rank! <= 3 ? FrColors.orchid : Colors.black54, borderRadius: const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(10))), child: Text('$rank', style: FrText.body(size: 12.5, color: Colors.white, weight: FontWeight.w800))))
              else if (b.mono == Monetisation.free)
                Positioned(left: 6, top: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF12724A), borderRadius: BorderRadius.circular(20)), child: Text('FREE', style: FrText.body(size: 8.5, color: Colors.white, weight: FontWeight.w800)))),
            ]),
            const SizedBox(height: 8),
            Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12.5, color: FrColors.text, weight: FontWeight.w600, height: 1.25)),
            const SizedBox(height: 2),
            Text(b.genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11.5, color: FrColors.orchid, weight: FontWeight.w500)),
          ]),
        ),
      );
}

class BookRow extends StatelessWidget {
  const BookRow(this.b, {super.key, this.rank, this.trailing});
  final Book b;
  final int? rank;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => openBook(context, b),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Cover.book(b, width: 74, shadow: false),
              if (rank != null) Positioned(left: 0, top: 0, child: Container(width: 22, height: 22, alignment: Alignment.center, decoration: BoxDecoration(color: rank! <= 3 ? FrColors.orchid : Colors.black54, borderRadius: const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(8))), child: Text('$rank', style: FrText.body(size: 11.5, color: Colors.white, weight: FontWeight.w800)))),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 15, color: FrColors.text, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(b.blurb, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12.5, height: 1.4)),
                const SizedBox(height: 7),
                Row(children: [
                  Expanded(child: Text([b.genre, ...b.tags.take(1)].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11.5, color: FrColors.orchid))),
                  const Icon(Icons.local_fire_department_outlined, size: 14, color: Color(0xFFC77A1E)),
                  Text(' ${compact(b.reads)}', style: FrText.body(size: 11.5, color: const Color(0xFFC77A1E), weight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  RatingText(b),
                ]),
              ]),
            ),
            if (trailing != null) trailing!,
          ]),
        ),
      );
}

/// Rounded white card used across the app.
class FrCard extends StatelessWidget {
  const FrCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.margin});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: FrColors.plum.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 6))]),
        child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(20), onTap: onTap, child: Padding(padding: padding, child: child))),
      );
}

class FrChip extends StatelessWidget {
  const FrChip(this.label, {super.key, this.selected = false, this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(color: selected ? FrColors.ink : Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: selected ? FrColors.ink : FrColors.line)),
          child: Text(label, style: FrText.body(size: 13, color: selected ? Colors.white : FrColors.ink, weight: FontWeight.w700)),
        ),
      );
}

class IconCircle extends StatelessWidget {
  const IconCircle(this.icon, {super.key, this.onTap, this.dot = false, this.dark = false});
  final IconData icon;
  final VoidCallback? onTap;
  final bool dot, dark;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: dark ? Colors.black.withValues(alpha: .35) : Colors.white, shape: BoxShape.circle, border: dark ? null : Border.all(color: FrColors.line)), child: Icon(icon, size: 21, color: dark ? Colors.white : FrColors.ink)),
          if (dot) Positioned(right: 2, top: 2, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: FrColors.orchid, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
        ]),
      );
}

/// Guests can browse; anything that writes needs an account. Returns true when signed in.
bool gate(BuildContext c) {
  if (!AppState.I.guest || !AppState.online) return true;
  Navigator.of(c).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
  return false;
}

void openAuthor(BuildContext c, String name) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => AuthorProfile(name: name)));

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(m)));

String ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  return '${t.day}/${t.month}/${t.year}';
}

class FollowPill extends StatelessWidget {
  const FollowPill(this.author, {super.key});
  final String author;
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final on = s.following.contains(author);
    return GestureDetector(
      onTap: () {
        if (gate(context)) s.toggleFollow(author);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(color: on ? Colors.white : FrColors.ink, borderRadius: BorderRadius.circular(30), border: Border.all(color: on ? FrColors.line : FrColors.ink)),
        child: Text(on ? 'Following' : 'Follow', style: FrText.body(size: 12.5, color: on ? FrColors.ink : Colors.white, weight: FontWeight.w800)),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.title, this.body, {super.key, this.action, this.onTap});
  final IconData icon;
  final String title, body;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(36, 48, 36, 24),
        child: SizedBox(width: double.infinity, child: Column(children: [
          Container(width: 76, height: 76, decoration: const BoxDecoration(color: FrColors.chip, shape: BoxShape.circle), child: Icon(icon, size: 32, color: FrColors.ink)),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: FrText.display(size: 24)),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: FrText.body(size: 14)),
          if (action != null) ...[
            const SizedBox(height: 18),
            GestureDetector(onTap: onTap, child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13), decoration: BoxDecoration(color: FrColors.ink, borderRadius: BorderRadius.circular(30)), child: Text(action!, style: FrText.body(size: 13.5, color: Colors.white, weight: FontWeight.w800)))),
          ],
        ])),
      );
}

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16, this.onTap});
  final int value;
  final double size;
  final ValueChanged<int>? onTap;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: onTap == null ? null : () => onTap!(i),
            child: Padding(padding: EdgeInsets.only(right: size * .12), child: Icon(i <= value ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: i <= value ? const Color(0xFFF2A900) : const Color(0xFFCFC6D4))),
          ),
      ]);
}


/// The ZUBA token: a round gold-rimmed coin. Replaces the generic coin icon everywhere.
class ZubaIcon extends StatelessWidget {
  const ZubaIcon({super.key, this.size = 20, this.color});
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => Image.asset('assets/zuba_coin.png', width: size, height: size, fit: BoxFit.cover, filterQuality: FilterQuality.medium);
}
