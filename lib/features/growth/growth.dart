import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'offline.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../state/app_state.dart';
import '../../core/pay_flow.dart';
import '../../data/models.dart';
import '../discover/book_detail.dart';
import '../profile/notifications_screen.dart';
import '../profile/extras.dart' show RewardsScreen;
import '../author/author_profile.dart';
import '../community/community_screen.dart';

const _blue = Color(0xFF2F6BFF), _red = Color(0xFFE5484D);

/// Opens whatever a notification is about: the book, the exact chapter comment, or the inbox.
Future<void> openNotification(BuildContext context, AppNotification n) async {
  final s = AppState.I;
  final ref = n.ref ?? '';
  if (ref.isEmpty) return;
  final p = ref.split(':');
  Book? find(String id) {
    for (final b in s.books) {
      if (b.id == id) return b;
    }
    return null;
  }

  if (n.kind == 'message' || ref == 'inbox') {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InboxScreen()));
  } else if (p[0] == 'task') {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardsScreen()));
  } else if (p[0] == 'user' && p.length > 1) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AuthorProfile(name: p.sublist(1).join(':'))));
  } else if (p[0] == 'post') {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CommunityScreen()));
  } else if (p[0] == 'book' && p.length > 1) {
    final b = find(p[1]);
    if (b != null) openBook(context, b);
  } else if (p[0] == 'chapter' && p.length > 2) {
    final b = find(p[1]);
    if (b == null) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookDetail(book: b)));
    if (context.mounted) showChapterComments(context, b, int.tryParse(p[2]) ?? 1);
  }
}

// ───────── Chapter comments ─────────

void showChapterComments(BuildContext context, Book b, int ch) {
  showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => _Comments(book: b, ch: ch));
}

class _Comments extends StatefulWidget {
  const _Comments({required this.book, required this.ch});
  final Book book;
  final int ch;
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  final _s = AppState.I;
  final _t = TextEditingController();
  List<Map<String, dynamic>>? _rows;
  bool _busy = false;
  int? _parent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _s.api('ch-comments', {'bookId': widget.book.id, 'n': widget.ch});
    if (mounted) setState(() => _rows = [for (final x in (r?['comments'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)]);
  }

  Future<void> _send() async {
    final text = _t.text.trim();
    if (text.isEmpty || _busy) return;
    if (_s.guest) return toast(context, 'Log in to comment.');
    setState(() => _busy = true);
    final r = await _s.api('ch-comment', {'bookId': widget.book.id, 'n': widget.ch, 'body': text, if (_parent != null) 'parentId': _parent});
    if (!mounted) return;
    setState(() => _busy = false);
    if (r == null) return toast(context, _s.lastError ?? 'Could not post your comment.');
    _t.clear();
    _parent = null;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Row(children: [Expanded(child: Text('Chapter ${widget.ch} comments', style: FrText.display(size: 22)))])),
          Expanded(
            child: rows == null
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? const EmptyState(Icons.forum_outlined, 'No comments yet', 'Be the first to share what you thought of this chapter.')
                    : ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
                        for (final c in rows)
                          Padding(
                            padding: EdgeInsets.only(bottom: 12, left: c['parent_id'] != null ? 26 : 0),
                            child: FrCard(
                              padding: const EdgeInsets.all(12),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${c['author']}', style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800)),
                                const SizedBox(height: 3),
                                Text('${c['body']}', style: FrText.body(size: 13.5, color: FrColors.ink)),
                                if (c['parent_id'] == null) GestureDetector(onTap: () => setState(() => _parent = (c['id'] as num).toInt()), child: Padding(padding: const EdgeInsets.only(top: 6), child: Text('Reply', style: FrText.body(size: 12, weight: FontWeight.w700)))),
                              ]),
                            ),
                          ),
                      ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(children: [
              Expanded(child: TextField(controller: _t, maxLength: 600, decoration: InputDecoration(hintText: _parent == null ? 'Add a comment' : 'Write a reply', counterText: ''))),
              const SizedBox(width: 8),
              IconCircle(Icons.send_rounded, onTap: _send),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────── Author calendar ─────────


// ───────── Author inbox ─────────

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxState();
}

class _InboxState extends State<InboxScreen> {
  final _t = TextEditingController();
  List<Map<String, dynamic>> _rows = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AppState.I.api('inbox');
    if (mounted && r != null) setState(() => _rows = [for (final x in (r['messages'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)]);
  }

  Future<void> _send() async {
    final text = _t.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    final r = await AppState.I.api('inbox-send', {'body': text});
    if (!mounted) return;
    setState(() => _busy = false);
    if (r == null) return toast(context, AppState.I.lastError ?? 'Could not send.');
    _t.clear();
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text('Messages', style: FrText.display(size: 28))])),
            Expanded(
              child: _rows.isEmpty
                  ? const EmptyState(Icons.mail_outline_rounded, 'No messages yet', 'Our editors can message you here, and you can reply.')
                  : ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                      for (final m in _rows)
                        Align(
                          alignment: m['from_staff'] == true ? Alignment.centerLeft : Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                            decoration: BoxDecoration(color: m['from_staff'] == true ? FrColors.chip : FrColors.ink, borderRadius: BorderRadius.circular(16)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if (m['from_staff'] == true) Text('${m['staff'] ?? 'Fictiva team'}', style: FrText.body(size: 11, weight: FontWeight.w800)),
                              Text('${m['body']}', style: FrText.body(size: 13.5, color: m['from_staff'] == true ? FrColors.ink : Colors.white)),
                            ]),
                          ),
                        ),
                    ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 12), child: Row(children: [Expanded(child: TextField(controller: _t, maxLength: 1500, decoration: const InputDecoration(hintText: 'Reply', counterText: ''))), const SizedBox(width: 8), IconCircle(Icons.send_rounded, onTap: _send)])),
          ]),
        ),
      );
}

// ───────── Server-driven pieces: banners, contests, tasks, social, guidelines, memberships ─────────

String naira(num n) => '₦${n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}';

Future<void> openLink(BuildContext context, String url) async {
  final u = Uri.tryParse(url);
  if (u == null || u.scheme != 'https') return toast(context, 'That link cannot be opened.');
  if (!await launchUrl(u, mode: LaunchMode.externalApplication) && context.mounted) toast(context, 'Could not open the link.');
}

/// Admin-uploaded banner. Shown exactly as uploaded with no overlay so the artwork stays clear.
class ServerBanner extends StatelessWidget {
  const ServerBanner(this.b, {super.key});
  final Map<String, dynamic> b;
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return GestureDetector(
      onTap: () {
        if (b['book_id'] != null) {
          for (final k in s.books) {
            if (k.id == b['book_id']) {
              openBook(context, k);
              return;
            }
          }
        }
        if (b['contest_id'] != null) {
          for (final c in (s.cfg['contests'] as List? ?? const [])) {
            if (c['id'] == b['contest_id']) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => ContestScreen(Map<String, dynamic>.from(c as Map))));
              return;
            }
          }
        }
        if (b['link'] != null) openLink(context, '${b['link']}');
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: FrColors.chip),
        child: Image.network(AppState.assetUrl('${b['asset']}'), fit: BoxFit.cover, width: double.infinity, errorBuilder: (_, __, ___) => const SizedBox()),
      ),
    );
  }
}

class ContestScreen extends StatelessWidget {
  const ContestScreen(this.c, {super.key});
  final Map<String, dynamic> c;
  @override
  Widget build(BuildContext context) {
    final ends = DateTime.tryParse('${c['ends_at']}')?.toLocal();
    final left = ends == null ? null : ends.difference(DateTime.now()).inDays;
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        Stack(children: [
          if (c['banner_asset'] != null) AspectRatio(aspectRatio: 9 / 4, child: Image.network(AppState.assetUrl('${c['banner_asset']}'), fit: BoxFit.cover)) else Container(height: 160, color: FrColors.plumDeep),
          SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)))),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${c['title']}', style: FrText.display(size: 30)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (c['prize'] != null && '${c['prize']}'.isNotEmpty) _pill(Icons.emoji_events_rounded, '${c['prize']}'),
              if (left != null) _pill(Icons.timer_outlined, left <= 0 ? 'Ends today' : '$left day${left == 1 ? '' : 's'} left'),
            ]),
            const SizedBox(height: 18),
            Text('${c['body']}', style: FrText.body(size: 14.5, color: FrColors.ink).copyWith(height: 1.55)),
          ]),
        ),
      ]),
    );
  }

  Widget _pill(IconData i, String t) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(30)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, size: 16), const SizedBox(width: 6), Text(t, style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w700))]));
}

/// Social icons from the admin settings. Nothing shows until the admin adds a network.
class SocialRow extends StatelessWidget {
  const SocialRow({super.key});
  static const _icons = {
    'facebook': Icons.facebook_rounded, 'x': Icons.close_rounded, 'instagram': Icons.camera_alt_outlined, 'tiktok': Icons.music_note_rounded, 'youtube': Icons.play_arrow_rounded,
    'whatsapp': Icons.chat_rounded, 'telegram': Icons.send_rounded, 'discord': Icons.forum_rounded, 'linkedin': Icons.work_outline_rounded, 'website': Icons.language_rounded,
  };
  @override
  Widget build(BuildContext context) {
    final list = [for (final x in (AppState.I.cfg['social'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final x in list)
          GestureDetector(onTap: () => openLink(context, '${x['url']}'), child: Container(width: 38, height: 38, margin: const EdgeInsets.symmetric(horizontal: 5), decoration: const BoxDecoration(color: FrColors.plumDeep, shape: BoxShape.circle), child: Icon(_icons['${x['id']}'] ?? Icons.link_rounded, size: 19, color: Colors.white))),
      ]),
    );
  }
}

class GuidelinesScreen extends StatelessWidget {
  const GuidelinesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final t = '${AppState.I.cfg['guidelines'] ?? ''}'.trim();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Content guidelines', style: FrText.display(size: 26)))]),
          const SizedBox(height: 16),
          Text(t.isEmpty ? 'Our content guidelines will be published here soon.' : t, style: FrText.body(size: 14, color: FrColors.ink).copyWith(height: 1.55)),
        ]),
      ),
    );
  }
}

/// Tasks pushed by the admin. Open the link, wait a moment, then claim the reward.
class ServerTasks extends StatefulWidget {
  const ServerTasks({super.key});
  @override
  State<ServerTasks> createState() => _ServerTasksState();
}

class _ServerTasksState extends State<ServerTasks> {
  final _s = AppState.I;
  final _started = <int>{};
  @override
  Widget build(BuildContext context) {
    final tasks = [for (final x in (_s.cfg['tasks'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 22, 16, 10), child: Text('Special tasks', style: FrText.display(size: 21))),
      for (final t in tasks)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: FrCard(
            child: Row(children: [
              Container(width: 42, height: 42, decoration: const BoxDecoration(color: FrColors.chip, shape: BoxShape.circle), child: const Icon(Icons.task_alt_rounded)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${t['title']}', style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700)),
                if ('${t['descr'] ?? ''}'.isNotEmpty) Text('${t['descr']}', style: FrText.body(size: 12)),
                Text('${(t['coins'] ?? 0) > 0 ? '+${t['coins']} bonus ZUBA' : ''}${(t['gems'] ?? 0) > 0 ? '  +${t['gems']} gem' : ''}', style: FrText.body(size: 12, color: FrColors.orchid, weight: FontWeight.w700)),
              ])),
              if (t['claimed'] == true)
                const Text('Claimed')
              else if (_started.contains(t['id']))
                FilledButton(onPressed: () => _claim(t), child: const Text('Claim'))
              else
                FilledButton(onPressed: () => _start(t), child: const Text('Start')),
            ]),
          ),
        ),
    ]);
  }

  Future<void> _start(Map<String, dynamic> t) async {
    if (_s.guest) return toast(context, 'Log in to earn rewards.');
    final r = await _s.api('task-start', {'taskId': t['id']});
    if (!mounted) return;
    if (r == null) return toast(context, _s.lastError ?? 'Could not start.');
    setState(() => _started.add((t['id'] as num).toInt()));
    if ('${t['link'] ?? ''}'.isNotEmpty) openLink(context, '${t['link']}');
    toast(context, 'Finish the task, then come back and tap Claim.');
  }

  Future<void> _claim(Map<String, dynamic> t) async {
    final r = await _s.api('task-claim', {'taskId': t['id']});
    if (!mounted) return;
    if (r == null) return toast(context, _s.lastError ?? 'Not ready yet. Try again in a moment.');
    toast(context, 'Reward added');
    await _s.refresh();
    if (mounted) setState(() {});
  }
}


/// Author badge for writers, reader badge for everyone else. It changes once someone becomes an author.
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.author});
  final bool author;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: author ? FrColors.gold : Colors.white24, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(author ? Icons.edit_rounded : Icons.auto_stories_rounded, size: 12, color: author ? FrColors.ink : Colors.white), const SizedBox(width: 4), Text(author ? 'Author' : 'Reader', style: FrText.body(size: 11, color: author ? FrColors.ink : Colors.white, weight: FontWeight.w800))]),
      );
}

/// Short Story Membership: weekly, monthly or yearly. Prices come from the admin settings.
class ShortMembershipScreen extends StatelessWidget {
  const ShortMembershipScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    if (s.cfg.isEmpty) s.loadConfig();
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final p = Map<String, dynamic>.from((s.cfg['shortPlans'] as Map?) ?? const {});
        final until = s.shortUntil;
        final active = until != null && until.isAfter(DateTime.now());
        Widget plan(String id, String name, String blurb, num? price, {String? note, bool hot = false}) {
          if (price == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () async {
                if (!gate(context)) return;
                final ok = await payFlow(context, {'kind': 'short', 'plan': id});
                if (ok && context.mounted) toast(context, 'Short Story Membership is active.');
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: hot ? FrColors.orchid : FrColors.line, width: hot ? 1.6 : 1)),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Text(name, style: FrText.display(size: 19)), if (hot) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: FrColors.blush, borderRadius: BorderRadius.circular(10)), child: Text('Limited offer', style: FrText.body(size: 10.5, color: FrColors.orchid, weight: FontWeight.w800)))]),
                    Text(blurb, style: FrText.body(size: 12)),
                    if (note != null) Text(note, style: FrText.body(size: 11.5, color: FrColors.muted)),
                  ])),
                  Text(naira(price), style: FrText.display(size: 20)),
                ]),
              ),
            ),
          );
        }

        final w = p['weekly'] as Map?, m = p['monthly'] as Map?, y = p['yearly'] as Map?;
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
              Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Short Story Membership', style: FrText.display(size: 24)))]),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF1E0710), FrColors.plumDeep])),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(active ? 'Active until ${until.day}/${until.month}/${until.year}' : 'Read every short story', style: FrText.display(size: 22, color: Colors.white)),
                  const SizedBox(height: 10),
                  for (final t in const ['Unlimited access to every short story', 'No ZUBA needed for short story chapters', 'No ad breaks while you read short stories', 'New short stories added all the time']) Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [const Icon(Icons.check_circle_rounded, size: 17, color: FrColors.gold), const SizedBox(width: 8), Expanded(child: Text(t, style: FrText.body(size: 13, color: Colors.white)))])),
                ]),
              ),
              const SizedBox(height: 16),
              plan('weekly', 'Weekly', 'First week at the intro price', w?['ngn'] as num?, hot: true, note: w?['renew_ngn'] != null ? 'Then ${naira(w!['renew_ngn'] as num)} a week' : null),
              plan('monthly', 'Monthly', '30 days of short stories', m?['ngn'] as num?),
              plan('yearly', 'Yearly', 'Best value for avid readers', y?['ngn'] as num?),
              Text('Payments are one-off for the period you choose. Renew any time from this page.', style: FrText.body(size: 12)),
            ]),
          ),
        );
      },
    );
  }
}


class AgeBadge extends StatelessWidget {
  const AgeBadge(this.rating, {super.key});
  final String rating;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: rating == '18+' ? _red : FrColors.chip, borderRadius: BorderRadius.circular(8)),
        child: Text(rating == 'all' ? 'All ages' : rating, style: FrText.body(size: 11.5, color: rating == '18+' ? Colors.white : FrColors.ink, weight: FontWeight.w800)),
      );
}

/// Gift the author or vote with gems. Gift prices and names come from the admin settings.
class SupportBar extends StatelessWidget {
  const SupportBar({super.key, required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: () => _gift(context), icon: const Icon(Icons.card_giftcard_rounded, size: 18), label: const Text('Gift'))),
      const SizedBox(width: 8),
      Expanded(child: DownloadButton(book: book)),
      const SizedBox(width: 8),
      Expanded(child: OutlinedButton.icon(onPressed: () async {
        if (!gate(context)) return;
        final r = await s.api('gem-vote', {'bookId': book.id, 'gems': 1});
        if (!context.mounted) return;
        toast(context, r == null ? (s.lastError ?? 'You need a gem to vote.') : 'Thanks for voting with a gem');
        if (r != null) s.refresh();
      }, icon: const Icon(Icons.diamond_rounded, size: 18), label: Text('Vote · ${book.votes}'))),
    ]);
  }

  void _gift(BuildContext context) {
    if (!gate(context)) return;
    final gifts = [for (final x in (AppState.I.cfg['gifts'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Support ${book.author}', style: FrText.display(size: 22)),
          const SizedBox(height: 4),
          Text('Your gift goes to the author and shows on their story.', style: FrText.body(size: 12.5)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final g in gifts)
              GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  final r = await AppState.I.api('gift', {'bookId': book.id, 'giftId': g['id']});
                  if (!context.mounted) return;
                  toast(context, r == null ? (AppState.I.lastError ?? 'You need more ZUBA for that gift.') : 'Gift sent. Thank you!');
                  if (r != null) AppState.I.refresh();
                },
                child: Container(
                  width: 96,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(14)),
                  child: Column(children: [const Icon(Icons.redeem_rounded, color: FrColors.orchid), const SizedBox(height: 4), Text('${g['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12, color: FrColors.ink, weight: FontWeight.w700)), Row(mainAxisAlignment: MainAxisAlignment.center, children: [const ZubaIcon(size: 14), Text(' ${g['coins']}', style: FrText.body(size: 12, color: FrColors.ink, weight: FontWeight.w800))])]),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
