import 'package:flutter/material.dart';
import '../../core/images.dart';
import '../../core/theme.dart';
import '../../core/widgets/cover.dart';

/// Floating glass chip used over the photo art.
class FloatingChip extends StatelessWidget {
  const FloatingChip({super.key, required this.icon, required this.text, this.dark = false});
  final IconData icon;
  final String text;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
        decoration: BoxDecoration(
          color: dark ? FrColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: dark ? Colors.white : FrColors.plum),
          const SizedBox(width: 6),
          Text(text, style: FrText.body(size: 12, color: dark ? Colors.white : FrColors.ink, weight: FontWeight.w800)),
        ]),
      );
}

Widget _circle(int person, double size, double x, double y) => Positioned(
      left: x,
      top: y,
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 20, offset: const Offset(0, 10))]),
        child: ClipOval(child: Image.asset(Img.person(person), width: size, height: size, fit: BoxFit.cover, cacheWidth: 400)),
      ),
    );

/// 1 · Readers: a circle collage of real faces, like a community.
class ArtReaders extends StatelessWidget {
  const ArtReaders({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 330,
        height: 380,
        child: Stack(children: [
          _circle(3, 156, 90, 90),
          _circle(18, 104, 10, 30),
          _circle(0, 96, 222, 20),
          _circle(21, 92, 238, 160),
          _circle(15, 112, 0, 178),
          _circle(9, 84, 120, 262),
          _circle(22, 70, 232, 270),
          const Positioned(left: 28, top: 322, child: FloatingChip(icon: Icons.auto_stories_rounded, text: 'Chapter 12 unlocked')),
          const Positioned(right: 0, top: 118, child: FloatingChip(icon: Icons.favorite_rounded, text: '2.4M reads', dark: true)),
        ]),
      );
}

/// 2 · Authors: big portrait with earnings + a cover.
class ArtAuthors extends StatelessWidget {
  const ArtAuthors({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 330,
        height: 380,
        child: Stack(children: [
          Positioned(
            left: 40,
            top: 6,
            child: Transform.rotate(
              angle: -.05,
              child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(40), border: Border.all(color: Colors.white, width: 5), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 28, offset: const Offset(0, 14))]),
                child: Photo(Img.person(22), width: 226, height: 300, radius: 34),
              ),
            ),
          ),
          Positioned(right: 4, bottom: 8, child: Cover(asset: 'assets/img/cover_b1.jpg', title: 'The Alpha\'s Chosen Bride', author: 'Amara Nwosu', width: 104, angle: 6)),
          const Positioned(left: 0, bottom: 62, child: FloatingChip(icon: Icons.payments_rounded, text: '\$485 earned', dark: true)),
          const Positioned(left: 14, top: 40, child: FloatingChip(icon: Icons.edit_rounded, text: 'Chapter 49 live')),
          const Positioned(right: 0, top: 120, child: FloatingChip(icon: Icons.person_add_alt_1_rounded, text: '+320 followers')),
        ]),
      );
}

/// 3 · Discover: fan of photographic covers.
class ArtDiscover extends StatelessWidget {
  const ArtDiscover({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 330,
        height: 380,
        child: Stack(alignment: Alignment.center, children: [
          const Positioned(left: 0, top: 70, child: Cover(asset: 'assets/img/cover_b2.jpg', title: 'Crown of Ember and Ash', author: 'Tobi Adeyemi', width: 126, angle: -10)),
          const Positioned(right: 0, top: 70, child: Cover(asset: 'assets/img/cover_b7.jpg', title: 'Moonbound', author: 'Amara Nwosu', width: 126, angle: 10)),
          const Positioned(top: 8, child: Cover(asset: 'assets/img/cover_b4.jpg', title: 'Marry Me, Mr. CEO', author: 'Zainab Bello', width: 160)),
          const Positioned(bottom: 34, left: 18, child: FloatingChip(icon: Icons.local_fire_department_rounded, text: 'Trending #1')),
          const Positioned(bottom: 4, right: 20, child: FloatingChip(icon: Icons.star_rounded, text: '4.9 · 3.1M reads', dark: true)),
        ]),
      );
}

/// 4 · Join: faces + covers.
class ArtJoin extends StatelessWidget {
  const ArtJoin({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 330,
        height: 380,
        child: Stack(children: [
          _circle(13, 130, 100, 40),
          _circle(4, 90, 12, 86),
          _circle(12, 84, 232, 78),
          _circle(7, 76, 36, 238),
          _circle(16, 86, 218, 232),
          const Positioned(left: 116, top: 214, child: Cover(asset: 'assets/img/cover_b9.jpg', title: 'Heart Under Contract', author: 'Zainab Bello', width: 92, angle: -4)),
          const Positioned(left: 70, top: 340, child: FloatingChip(icon: Icons.groups_rounded, text: 'Read. Write. Belong.')),
        ]),
      );
}
