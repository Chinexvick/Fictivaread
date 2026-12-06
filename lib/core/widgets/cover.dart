import 'package:flutter/material.dart';
import '../theme.dart';
import '../images.dart';
import '../../data/models.dart';

/// Photographic book cover with serif title, like a real jacket.
class Cover extends StatelessWidget {
  const Cover({super.key, this.asset, this.image, required this.title, required this.author, this.width = 110, this.angle = 0, this.shadow = true, this.bare = false});
  Cover.book(Book b, {Key? key, double width = 110, double angle = 0, bool shadow = true})
      : this(key: key, image: coverImage(b), title: b.title, author: b.author, width: width, angle: angle, shadow: shadow, bare: b.cover != null);

  final String? asset;
  final ImageProvider? image;
  final String title, author;
  final double width, angle;
  final bool shadow;
  /// An author-designed cover already carries its own title, so no text is overlaid.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final h = width * 1.5;
    final r = width * 0.1;
    return Transform.rotate(
      angle: angle * 3.14159 / 180,
      child: Container(
        width: width,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r),
          boxShadow: shadow ? [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: width * .18, offset: Offset(0, width * .08))] : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r),
          child: Stack(fit: StackFit.expand, children: [
            Image(image: image ?? ResizeImage.resizeIfNeeded(500, null, AssetImage(asset!)), fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => Image.asset('assets/img/cover_x1.jpg', fit: BoxFit.cover, cacheWidth: 500)),
            if (!bare) DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [.35, 1], colors: [Colors.transparent, Colors.black.withValues(alpha: .82)]))),
            if (!bare) Positioned(
              left: width * .09,
              right: width * .09,
              bottom: width * .09,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: FrText.cover(size: width * .125)),
                SizedBox(height: width * .03),
                Text(author.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: width * .058, color: Colors.white70, weight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
