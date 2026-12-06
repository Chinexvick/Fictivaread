import 'package:flutter/material.dart';
import '../data/models.dart';
import '../state/app_state.dart';

/// Real photography bundled with the app (Unsplash licence).
class Img {
  static const _coverById = {
    'b1': 'b1', 'b2': 'b2', 'b3': 'b3', 'b4': 'b4', 'b5': 'b5', 'b6': 'b6',
    'b7': 'b7', 'b8': 'b8', 'b9': 'b9', 'b10': 'b10', 'b11': 'b11', 'b12': 'b12',
  };
  static const _extra = ['x1', 'x2', 'x3', 'x4'];

  static const _made = {'b13', 'b14', 'b15', 'b16', 'b17', 'b18', 'b19', 'b20', 'b21', 'b22', 's1', 's2', 's3', 's4', 's5', 's6'};

  static String cover(Book b) {
    final k = _coverById[b.id] ?? (_made.contains(b.id) ? b.id : _extra[b.id.hashCode.abs() % _extra.length]);
    return 'assets/img/cover_$k.jpg';
  }

  static const _authors = {
    'Amara Nwosu': 15,
    'Tobi Adeyemi': 7,
    'Chidi Okafor': 13,
    'Zainab Bello': 18,
    'Femi Alade': 1,
    'Ngozi Eze': 17,
    'Kemi Adebayo': 4,
    'Ada Obi': 9,
  };
  static String person(int i) => 'assets/img/person_${i % 24}.jpg';
  static String avatar(String name) => person(_authors[name] ?? name.hashCode.abs());
}

class Photo extends StatelessWidget {
  const Photo(this.asset, {super.key, this.size, this.radius = 0, this.fit = BoxFit.cover, this.width, this.height});
  final String asset;
  final double? size, width, height;
  final double radius;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(asset, width: width ?? size, height: height ?? size, fit: fit, cacheWidth: 600),
      );
}

/// Uploaded cover when the author added one, otherwise a bundled photograph.
ImageProvider coverImage(Book b, {int width = 500}) => ResizeImage.resizeIfNeeded(width, null, b.cover != null && AppState.online ? NetworkImage(AppState.assetUrl(b.cover!)) : AssetImage(Img.cover(b)) as ImageProvider);

ImageProvider avatarImage(String name, {String? override}) {
  final a = override ?? AppState.I.avatarOf(name);
  final ImageProvider p = a == null
      ? AssetImage(Img.avatar(name))
      : a.startsWith('p:')
          ? AssetImage(Img.person(int.tryParse(a.substring(2)) ?? 0))
          : NetworkImage(AppState.assetUrl(a));
  return ResizeImage.resizeIfNeeded(300, null, p);
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 40, this.ring = false, this.pic});
  final String name;
  final double size;
  final bool ring;
  final String? pic;
  @override
  Widget build(BuildContext context) {
    final img = ClipOval(
      child: Image(
        image: avatarImage(name, override: pic),
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => Image.asset(Img.avatar(name), width: size, height: size, fit: BoxFit.cover, cacheWidth: 300),
      ),
    );
    if (!ring) return img;
    return Container(padding: const EdgeInsets.all(2.5), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFD23B74), Color(0xFF7A1238)])), child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: img));
  }
}
