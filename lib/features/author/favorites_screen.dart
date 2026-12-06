import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import 'author_api.dart';

/// How many readers have saved each of the writer's books. Refreshes on its own while open.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavState();
}

class _FavState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> _items = [];
  int _total = 0;
  bool _loading = true;
  Timer? _t;
  final Map<String, int> _was = {};

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await AuthorApi.I.post('favs');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r != null) {
        for (final b in _items) {
          _was['${b['id']}'] = (b['saves'] as num).toInt();
        }
        _items = [for (final b in (r['items'] as List? ?? const [])) b as Map<String, dynamic>];
        _total = (r['total'] as num? ?? 0).toInt();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
                    Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Favorites', style: FrText.display(size: 28)))]),
                    const SizedBox(height: 6),
                    Text('How many readers saved each of your books. Updates live.', style: FrText.body(size: 13)),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: FrColors.plum, borderRadius: BorderRadius.circular(22)),
                      child: Row(children: [
                        const Icon(Icons.favorite_rounded, color: Colors.white, size: 30),
                        const SizedBox(width: 12),
                        Expanded(child: Text('Total saves', style: FrText.body(size: 14, color: Colors.white70))),
                        Text('$_total', style: FrText.display(size: 34, color: Colors.white)),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    if (_items.isEmpty) FrCard(child: EmptyState(Icons.favorite_border_rounded, 'No published books yet', 'When readers save your books, the numbers show here.')),
                    for (final b in _items)
                      FrCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          Expanded(child: Text('${b['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w800))),
                          const SizedBox(width: 10),
                          const Icon(Icons.favorite_rounded, size: 18, color: Color(0xFFE5484D)),
                          const SizedBox(width: 6),
                          AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: Text('${b['saves']}', key: ValueKey('${b['id']}-${b['saves']}'), style: FrText.display(size: 24))),
                        ]),
                      ),
                  ]),
                ),
        ),
      );
}
