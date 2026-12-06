import 'package:flutter/material.dart';
import '../../core/images.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../state/app_state.dart';

/// Public author page: bio, followers, stories and recent posts.
class AuthorProfile extends StatefulWidget {
  const AuthorProfile({super.key, required this.name});
  final String name;
  @override
  State<AuthorProfile> createState() => _AuthorProfileState();
}

class _AuthorProfileState extends State<AuthorProfile> {
  int? _following;
  String get name => widget.name;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AppState.I.connections(name);
    if (mounted && c != null) setState(() => _following = c.following.length);
  }

  Future<void> _open(int tab) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ConnectionsScreen(name: name, tab: tab)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final books = s.books.where((b) => b.author == name).toList();
        final posts = s.posts.where((p) => p.author == name).toList();
        final reads = books.fold<int>(0, (a, b) => a + b.reads);
        final me = name == s.name && !s.guest;
        final bio = s.bioOf(name);
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Align(alignment: Alignment.centerLeft, child: IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)))),
              const SizedBox(height: 10),
              Center(child: Avatar(name, size: 116, ring: true)),
              const SizedBox(height: 16),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(name, textAlign: TextAlign.center, style: FrText.display(size: 32))),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Text(bio.isNotEmpty ? bio : (books.isEmpty ? 'Reader on Fictiva Read.' : 'Writes ${books.map((b) => b.genre).toSet().take(2).join(' and ')} on Fictiva Read.'), textAlign: TextAlign.center, style: FrText.body(size: 14)),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: FrCard(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => gate(context) ? _open(0) : null, child: _stat(compact(s.followersOf(name)), 'Followers')),
                    GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => gate(context) ? _open(1) : null, child: _stat(me ? '${s.following.length}' : '${_following ?? 0}', 'Following')),
                    _stat('${books.length}', 'Stories'),
                    _stat(compact(reads), 'Views'),
                  ]),
                ),
              ),
              if (!me) Padding(padding: const EdgeInsets.only(top: 16), child: Center(child: FollowPill(name))),
              if (books.isNotEmpty) const SectionHeader('Stories'),
              for (final b in books) BookRow(b),
              if (posts.isNotEmpty) const SectionHeader('Recent posts'),
              for (final p in posts.take(5))
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: FrCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.body, style: FrText.body(size: 14, color: FrColors.ink, height: 1.5)),
                      const SizedBox(height: 10),
                      Row(children: [const Icon(Icons.favorite_border_rounded, size: 16, color: FrColors.muted), Text('  ${p.likes}   ', style: FrText.body(size: 12)), const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: FrColors.muted), Text('  ${p.comments.length}', style: FrText.body(size: 12)), const Spacer(), Text(ago(p.at), style: FrText.body(size: 12))]),
                    ]),
                  ),
                ),
              if (books.isEmpty && posts.isEmpty) const EmptyState(Icons.auto_stories_outlined, 'Nothing published yet', 'Stories and posts from this member will show up here.'),
            ]),
          ),
        );
      },
    );
  }

  static Widget _stat(String v, String l) => Column(children: [Text(v, style: FrText.display(size: 22)), const SizedBox(height: 2), Text(l, style: FrText.body(size: 11.5))]);
}

/// Followers and following lists for a member, with a follow button on every row.
class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key, required this.name, this.tab = 0});
  final String name;
  final int tab;
  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  List<Map<String, dynamic>>? _followers, _following;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    AppState.I.connections(widget.name).then((c) {
      if (!mounted) return;
      setState(() {
        _failed = c == null;
        _followers = c?.followers;
        _following = c?.following;
      });
    });
  }

  Widget _list(List<Map<String, dynamic>>? rows, String empty) {
    if (_failed) return const EmptyState(Icons.wifi_off_rounded, 'Could not load', 'Check your connection and try again.');
    if (rows == null) return const Center(child: CircularProgressIndicator());
    if (rows.isEmpty) return EmptyState(Icons.people_outline_rounded, 'Nobody here yet', empty);
    return ListenableBuilder(
      listenable: AppState.I,
      builder: (context, _) => ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: rows.length,
        itemBuilder: (_, i) {
          final r = rows[i];
          final n = r['name'] as String;
          final mine = n == AppState.I.name && !AppState.I.guest;
          final bio = (r['bio'] ?? '') as String;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => openAuthor(context, n),
            leading: Avatar(n, size: 46),
            title: Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w800)),
            subtitle: bio.isEmpty ? null : Text(bio, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12)),
            trailing: mine ? null : FollowPill(n),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: widget.tab,
        child: Scaffold(
          body: SafeArea(
            child: Column(children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 26)))])),
              TabBar(labelColor: FrColors.ink, indicatorColor: FrColors.ink, labelStyle: FrText.body(size: 14, weight: FontWeight.w800), tabs: [Tab(text: 'Followers${_followers == null ? '' : ' ${_followers!.length}'}'), Tab(text: 'Following${_following == null ? '' : ' ${_following!.length}'}')]),
              Expanded(child: TabBarView(children: [_list(_followers, 'When people follow ${widget.name}, they will show up here.'), _list(_following, '${widget.name} is not following anyone yet.')])),
            ]),
          ),
        ),
      );
}
