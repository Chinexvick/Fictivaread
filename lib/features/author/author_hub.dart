import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/guidelines_dialog.dart';
import '../../core/theme.dart';
import '../../core/world_picker.dart';
import '../../data/world.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models.dart';
import '../../data/fan_rules.dart';
import '../../state/app_state.dart';
import 'author_api.dart';
import 'manuscript_import.dart';
import '../growth/growth.dart';
import 'earnings_screen.dart';
import 'author_center.dart';
import 'author_extras.dart';
import 'writing_calendar.dart';
import 'favorites_screen.dart';

void _go(BuildContext c, Widget w) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.title, this.sub, this.onTap, {this.badge});
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  final String? badge;
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 20, color: FrColors.ink)),
        title: Text(title, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w700)),
        subtitle: Text(sub, style: FrText.body(size: 11.5)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (badge != null) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: FrColors.orchid, borderRadius: BorderRadius.circular(20)), child: Text(badge!, style: FrText.body(size: 11, color: Colors.white, weight: FontWeight.w800))),
          const Icon(Icons.chevron_right_rounded, color: FrColors.muted),
        ]),
      );
}

class AuthorCenter extends StatefulWidget {
  const AuthorCenter({super.key});
  @override
  State<AuthorCenter> createState() => _AuthorCenterState();
}

class _AuthorCenterState extends State<AuthorCenter> {
  @override
  void initState() {
    super.initState();
    AuthorApi.I.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I, a = AuthorApi.I;
    return ListenableBuilder(
      listenable: Listenable.merge([s, a]),
      builder: (context, _) {
        final m = s.mine;
        final reads = m.fold<int>(0, (x, b) => x + b.reads);
        final drafts = a.manuscripts.where((x) => x['status'] == 'draft').length;
        final review = a.manuscripts.where((x) => !['draft', 'approved'].contains(x['status'])).length;
        final offers = a.contracts.where((c) => c['status'] == 'offered').length;
        void create() {
          if (gate(context)) _go(context, const NewStoryScreen());
        }

        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: a.refresh,
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
                Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Author Centre', style: FrText.display(size: 28))), IconCircle(Icons.add_rounded, onTap: create)]),
                const SizedBox(height: 6),
                Text('Write. Earn. Grow.', style: FrText.body(size: 13)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [FrColors.plum, FrColors.plumDeep], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(30)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Available to withdraw', style: FrText.body(size: 13, color: Colors.white70)),
                    const SizedBox(height: 2),
                    Text(usd(a.e('available')), style: FrText.display(size: 42, color: Colors.white)),
                    const SizedBox(height: 16),
                    Row(children: [
                      _dark('${m.length}', 'Stories'),
                      _dark(compact(reads), 'Views'),
                      _dark('${s.earn['subscribers'] ?? 0}', 'Subscribers'),
                      _dark(compact(s.earn['followers'] ?? s.followersOf(s.name)), 'Followers'),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                FrCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    _Tile(Icons.calendar_month_rounded, 'Writing Calendar', 'Blue days you wrote, red days you missed', () => _go(context, const AuthorCalendarScreen())),
                    _Tile(Icons.mail_outline_rounded, 'Messages', 'Chat with our editorial team', () => _go(context, const InboxScreen())),
                    _Tile(Icons.menu_book_rounded, 'My Books', '${m.length} published · $review in review', () => _go(context, const MyBooksScreen())),
                    _Tile(Icons.edit_note_rounded, 'Create New Book', 'Write chapters, then apply for a contract', create),
                    _Tile(Icons.drafts_outlined, 'Drafts', 'Stories you are still writing', () => _go(context, const MyBooksScreen(tab: 2)), badge: drafts == 0 ? null : '$drafts'),
                    _Tile(Icons.public_rounded, 'Published Stories', 'Live on Fictiva Read', () => _go(context, const MyBooksScreen(tab: 1))),
                    _Tile(Icons.view_list_rounded, 'Chapter Management', 'Add and edit chapters', () => _go(context, const MyBooksScreen())),
                    _Tile(Icons.insights_rounded, 'Writing Statistics', 'Views, words and chapters', () => _go(context, const WritingStatsScreen())),
                    _Tile(Icons.favorite_rounded, 'Favorites', 'How many readers saved each book', () => _go(context, const FavoritesScreen())),
                    _Tile(Icons.account_balance_wallet_outlined, 'Earnings', 'Balance, history and withdrawals', () => _go(context, const EarningsScreen())),
                    _Tile(Icons.handshake_outlined, 'Contracts', offers == 0 ? 'Offers from our editors' : '$offers offer${offers == 1 ? '' : 's'} waiting', () => _go(context, const ContractsScreen()), badge: offers == 0 ? null : '$offers'),
                    _Tile(Icons.rocket_launch_outlined, 'Promotions', 'Where your stories are featured', () => _go(context, const PromotionsScreen())),
                    _Tile(Icons.reviews_outlined, 'Reader Reviews', 'What readers say about your work', () => _go(context, const ReaderReviewsScreen())),
                    _Tile(Icons.campaign_outlined, 'Author Announcements', 'News from the editorial team', () => _go(context, const AnnouncementsScreen())),
                  ]),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _dark(String v, String l) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v, style: FrText.display(size: 21, color: Colors.white)), Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11, color: Colors.white60))]));
}

// ───────────────────────────── My Books ─────────────────────────────

String statusLabel(String s) => switch (s) {
      'draft' => 'Draft',
      'submitted' => 'Submitted',
      'resubmitted' => 'Resubmitted',
      'under_review' => 'Under review',
      'revisions' => 'Revisions requested',
      'se_approved' => 'With Head Editor',
      'rejected' => 'Not accepted',
      'approved' => 'Published',
      _ => s,
    };

class MyBooksScreen extends StatefulWidget {
  const MyBooksScreen({super.key, this.tab = 0});
  final int tab;
  @override
  State<MyBooksScreen> createState() => _MyBooksScreenState();
}

class _MyBooksScreenState extends State<MyBooksScreen> {
  late int _tab = widget.tab;
  @override
  void initState() {
    super.initState();
    AuthorApi.I.refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !AppState.I.guest && !AppState.I.authorGuidelinesOk) showGuidelinesAgree(context, author: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I, a = AuthorApi.I;
    return ListenableBuilder(
      listenable: Listenable.merge([s, a]),
      builder: (context, _) {
        final live = s.mine;
        final ms = a.manuscripts.where((x) => x['status'] != 'approved').toList();
        final drafts = ms.where((x) => x['status'] == 'draft').toList();
        final review = ms.where((x) => x['status'] != 'draft').toList();
        final cents = {for (final p in a.perBook) p['id']: (p['cents'] as num).toInt()};
        final views = live.fold<int>(0, (x, b) => x + b.reads);
        final tabs = ['All (${live.length + ms.length})', 'Published (${live.length})', 'Drafts (${drafts.length})', 'Under Review (${review.length})'];
        Widget stat(IconData i, String v, String l) => Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(18)), child: Row(children: [Icon(i, size: 20, color: FrColors.ink), const SizedBox(width: 8), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, maxLines: 1, style: FrText.body(size: 10.5)), Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 17))]))])));
        final rows = <Widget>[
          if (_tab == 0 || _tab == 1) for (final b in live) _liveRow(context, b, cents[b.id] ?? 0),
          if (_tab == 0 || _tab == 2) for (final m in drafts) _msRow(context, m),
          if (_tab == 0 || _tab == 3) for (final m in review) _msRow(context, m),
        ];
        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: a.refresh,
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
                Row(children: [
                  IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 14),
                  Expanded(child: Text('My Books', style: FrText.display(size: 28))),
                ]),
                const SizedBox(height: 4),
                Text('Manage your published books and monetisation settings.', style: FrText.body(size: 12.5)),
                const SizedBox(height: 14),
                Row(children: [stat(Icons.menu_book_rounded, '${live.length + ms.length}', 'Total Books'), const SizedBox(width: 8), stat(Icons.visibility_outlined, compact(views), 'Total Views')]),
                const SizedBox(height: 8),
                Row(children: [stat(Icons.toll_rounded, usd(a.e('share')), 'Total Earnings'), const SizedBox(width: 8), stat(Icons.verified_rounded, '${live.length}', 'Active Books')]),
                const SizedBox(height: 14),
                PillButton(label: 'Create New Book', icon: Icons.add_rounded, onPressed: () {
                  if (gate(context)) _go(context, const NewStoryScreen());
                }),
                const SizedBox(height: 14),
                SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (var i = 0; i < tabs.length; i++) Padding(padding: const EdgeInsets.only(right: 8), child: FrChip(tabs[i], selected: _tab == i, onTap: () => setState(() => _tab = i)))])),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  FrCard(child: EmptyState(Icons.menu_book_outlined, 'Nothing here yet', 'Write a story and apply for a contract. Once the editors approve it, it goes live.', action: 'Create New Book', onTap: () => _go(context, const NewStoryScreen()))),
                ...rows,
                const SizedBox(height: 14),
                const _MonetisationPanel(),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _liveRow(BuildContext context, Book b, int cents) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: FrCard(
          onTap: () => _go(context, ManageStory(book: b)),
          child: Row(children: [
            Cover.book(b, width: 52, shadow: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.display(size: 16.5).copyWith(height: 1.1)),
                const SizedBox(height: 3),
                Row(children: [Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF2E9E5B), shape: BoxShape.circle)), const SizedBox(width: 5), Text('Published · ${b.chapters} ch', style: FrText.body(size: 11.5))]),
                const SizedBox(height: 6),
                _mono(b),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(usd(cents), style: FrText.display(size: 16)),
              Text('Total Earnings', style: FrText.body(size: 10)),
              const SizedBox(height: 6),
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: FrColors.ink)), child: Text('Manage', style: FrText.body(size: 11.5, color: FrColors.ink, weight: FontWeight.w800))),
            ]),
          ]),
        ),
      );

  Widget _mono(Book b) {
    final (label, icon) = switch (b.mono) { Monetisation.free => ('Free Book', Icons.card_giftcard_rounded), Monetisation.coins => ('Paid with ZUBA', Icons.toll_rounded), Monetisation.tier => ('Tier (${usd(b.tierNaira)}/month)', Icons.workspace_premium_rounded) };
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 12, color: FrColors.ink), const SizedBox(width: 4), Text(label, style: FrText.body(size: 10.5, color: FrColors.ink, weight: FontWeight.w700))]));
  }

  Future<void> _confirmDelete(BuildContext context, Map<String, dynamic> m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this book?'),
        content: Text('"${m['title']}" and its chapters will be removed from your account. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: Color(0xFFB3261E)))),
        ],
      ),
    );
    if (ok != true) return;
    final err = await AuthorApi.I.run('ms-delete', {'id': m['id']});
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Book deleted')));
  }

  Widget _msRow(BuildContext context, Map<String, dynamic> m) {
    final a = AuthorApi.I;
    final st = m['status'] as String;
    final chapters = a.chaptersOf(m['id'] as String).length;
    final color = switch (st) { 'draft' => FrColors.muted, 'revisions' => const Color(0xFFC77700), 'rejected' => const Color(0xFFB3261E), _ => const Color(0xFF2E6BD1) };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FrCard(
        onTap: () => _go(context, st == 'draft' || st == 'revisions' || st == 'rejected' ? NewStoryScreen(msId: m['id'] as String) : SubmissionStatusScreen(msId: m['id'] as String)),
        child: Row(children: [
          Cover(image: m['cover_asset'] == null ? null : NetworkImage(AppState.assetUrl(m['cover_asset'] as String)), asset: 'assets/img/cover_x1.jpg', title: m['title'] as String, author: AppState.I.name, width: 52, bare: m['cover_asset'] != null),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m['title'] as String, maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.display(size: 16.5).copyWith(height: 1.1)),
              const SizedBox(height: 3),
              Text('$chapters chapter${chapters == 1 ? '' : 's'} · ${m['genre']}', style: FrText.body(size: 11.5)),
              const SizedBox(height: 6),
              Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)), child: Text(statusLabel(st), style: FrText.body(size: 10.5, color: color, weight: FontWeight.w800))),
            ]),
          ),
          Icon(st == 'draft' || st == 'revisions' || st == 'rejected' ? Icons.edit_outlined : Icons.chevron_right_rounded, color: FrColors.muted),
          if (st != 'under_review')
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB3261E)),
              onPressed: () => _confirmDelete(context, m),
            ),
        ]),
      ),
    );
  }
}

class _MonetisationPanel extends StatelessWidget {
  const _MonetisationPanel();
  @override
  Widget build(BuildContext context) {
    Widget opt(IconData i, String t, String d) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: FrColors.line)), child: Row(children: [Icon(i, color: FrColors.ink), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w800)), Text(d, style: FrText.body(size: 11.5))]))]));
    return FrCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.workspace_premium_rounded, color: FrColors.gold), const SizedBox(width: 8), Text('Monetisation Options', style: FrText.display(size: 19))]),
        const SizedBox(height: 4),
        Text('Choose how to monetise your book when publishing. You can only select one option per book.', style: FrText.body(size: 11.5)),
        const SizedBox(height: 12),
        opt(Icons.menu_book_rounded, 'Free Book', 'Readers access all chapters without payment.'),
        opt(Icons.toll_rounded, 'Earn with ZUBA', 'Choose which chapters are free. Paid chapters cost $chapterCoins ZUBA each, the same for every story.'),
        opt(Icons.workspace_premium_rounded, 'Tier (Monthly Book Subscription)', 'Set a monthly subscription price. Readers get access for 30 days after payment.'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.error_rounded, size: 18, color: FrColors.ink), const SizedBox(width: 6), Text('Important Notes', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800))]),
            const SizedBox(height: 6),
            Text('•  Changing monetisation after publishing is restricted. Switching from Free to ZUBA or Tier needs a formal request.\n•  Subscribers receive notifications before their subscription expires.', style: FrText.body(size: 11.5, color: FrColors.ink)),
          ]),
        ),
      ]),
    );
  }
}

// ───────────────────────────── New story ─────────────────────────────

class NewStoryScreen extends StatefulWidget {
  const NewStoryScreen({super.key, this.msId});
  final String? msId;
  @override
  State<NewStoryScreen> createState() => _NewStoryScreenState();
}

class _NewStoryScreenState extends State<NewStoryScreen> {
  final _t = TextEditingController(), _b = TextEditingController(), _tag = TextEditingController(), _tier = TextEditingController(text: '2.99');
  String _g = 'Romance';
  String _rating = '16+';
  final _warn = <String>{};
  final _other = TextEditingController();
  String? _cover, _id;
  final List<String> _tags = [];
  Monetisation _m = Monetisation.free;
  double _free = 5;
  bool _busy = false, _short = false, _fan = false, _fanOk = false;
  final _fanUni = TextEditingController(), _fanChars = TextEditingController();

  @override
  void initState() {
    super.initState();
    _id = widget.msId;
    final m = _id == null ? null : AuthorApi.I.ms(_id!);
    if (m != null) {
      _t.text = m['title'] as String;
      _b.text = (m['blurb'] ?? '') as String;
      _g = (m['genre'] ?? 'Romance') as String;
      _rating = (m['age_rating'] ?? '16+') as String;
      _warn.addAll(((m['warnings'] as List?) ?? const []).map((e) => '$e'));
      if (m['genre_other'] != null) {
        _g = 'Other';
        _other.text = '${m['genre_other']}';
      }
      _tags.addAll(((m['tags'] as List?) ?? const []).map((e) => '$e'));
      _m = Monetisation.values.firstWhere((x) => x.name == m['mono'], orElse: () => Monetisation.free);
      _free = ((m['free_chapters'] ?? 5) as num).toDouble().clamp(0, 20);
      _tier.text = (((m['tier_naira'] ?? 299) as num) / 100).toStringAsFixed(2);
      _cover = m['cover_asset'] as String?;
      _short = m['is_short'] == true;
      _fan = m['fanfiction'] == true;
      _fanOk = _fan && m['fan_accepted_at'] != null || _fan;
      _fanUni.text = '${m['fan_universe'] ?? ''}';
      _fanChars.text = '${m['fan_chars'] ?? ''}';
    }
    AuthorApi.I.refresh();
  }

  Map<String, dynamic> _body() => {
        if (_id != null) 'id': _id,
        'title': _t.text.trim(),
        'genre': _g,
        'genreOther': _g == 'Other' ? _other.text.trim() : null,
        'ageRating': _g == 'Erotic' ? '18+' : _rating,
        'warnings': _warn.toList(),
        'blurb': _b.text.trim(),
        'tags': _tags,
        'mono': _m.name,
        'free': _m == Monetisation.free ? 0 : _free.round(),
        'tier': ((double.tryParse(_tier.text) ?? 2.99) * 100).round(),
        'cover': _cover,
        'isShort': _short,
        'fanfiction': _fan,
        'fanAccepted': _fan && _fanOk,
        'fanUniverse': _fanUni.text.trim(),
        'fanChars': _fanChars.text.trim(),
        'outline': (_id == null ? null : AuthorApi.I.ms(_id!)?['outline']) ?? '',
        'characters': (_id == null ? null : AuthorApi.I.ms(_id!)?['characters']) ?? '',
        'aiUse': (_id == null ? null : AuthorApi.I.ms(_id!)?['ai_use']) ?? 'none',
      };

  Future<bool> _save({bool quiet = false}) async {
    if (_t.text.trim().isEmpty) {
      toast(context, 'Give your story a title first.');
      return false;
    }
    if (_fan && !_fanOk) {
      toast(context, 'Accept the fan fiction guidelines or switch fan fiction off.');
      return false;
    }
    if (_fan && _fanUni.text.trim().length < 2) {
      toast(context, 'Tell us which universe this fan fiction is based on.');
      return false;
    }
    setState(() => _busy = true);
    final id = await AuthorApi.I.saveDraft(_body());
    if (!mounted) return false;
    setState(() => _busy = false);
    if (id == null) {
      toast(context, AuthorApi.I.error ?? 'Could not save.');
      return false;
    }
    _id = id;
    if (!quiet) toast(context, 'Draft saved');
    return true;
  }

  Future<void> _addChapter([int? n]) async {
    if (!await _save(quiet: true) || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MsChapterEditor(msId: _id!, n: n)));
    if (mounted) setState(() {});
  }

  Future<void> _import() async {
    if (!await _save(quiet: true) || !mounted) return;
    List<Map<String, String>>? ch;
    try {
      ch = await ManuscriptImport.pick();
    } catch (e) {
      if (mounted) toast(context, '$e');
      return;
    }
    if (ch == null || !mounted) return;
    final total = ch.fold<int>(0, (a, c) => a + ManuscriptImport.words(c['body']!));
    final bad = [for (var i = 0; i < ch.length; i++) if (ManuscriptImport.words(ch[i]['body']!) < ManuscriptImport.minWords || ManuscriptImport.words(ch[i]['body']!) > ManuscriptImport.maxWords) i + 1];
    final have = AuthorApi.I.chaptersOf(_id!).isNotEmpty;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Upload manuscript'),
        content: Text(bad.isEmpty
            ? 'We found about $total words and will create ${ch!.length} chapters.${have ? ' Your current chapters will be replaced.' : ''}'
            : 'We found ${ch!.length} chapters, but chapter${bad.length > 1 ? 's' : ''} ${bad.take(6).join(', ')} ${bad.length > 1 ? 'are' : 'is'} not between 500 and 2,000 words. Add a "Chapter 1", "Chapter 2" line before each chapter, or edit the file, then try again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          if (bad.isEmpty) FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(have ? 'Replace and upload' : 'Upload')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final err = await AuthorApi.I.run('ms-import', {'id': _id, 'replace': true, 'chapters': ch});
    if (!mounted) return;
    setState(() => _busy = false);
    toast(context, err ?? '${ch.length} chapters uploaded');
  }

  Future<void> _apply() async {
    if (!await _save(quiet: true) || !mounted) return;
    if (AuthorApi.I.chaptersOf(_id!).isEmpty) return toast(context, 'Add at least one chapter before you apply.');
    if (_b.text.trim().length < 20) return toast(context, 'Write a short description of your story (at least 20 characters).');
    final total = AuthorApi.I.chaptersOf(_id!).fold<int>(0, (x, c) => x + ((c['words'] ?? (c['chars'] as num) / 6) as num).round());
    if (_short) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Is the whole story uploaded?'),
          content: const Text('For short stories, the entire manuscript is necessary before you apply. Applications with half a story will not be reviewed.'),
          actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Not yet')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Yes, it is complete'))],
        ),
      );
      if (ok != true || !mounted) return;
    } else if (total < contractMinWords) {
      return toast(context, 'You need at least $contractMinWords words before you can apply for a contract. You have about $total.');
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookApplicationScreen(msId: _id!)));
    if (mounted && !['draft', 'revisions', 'rejected'].contains(AuthorApi.I.ms(_id!)?['status'])) Navigator.pop(context);
  }

  void _addTag([String? v]) {
    final t = (v ?? _tag.text).trim();
    if (t.isEmpty) return;
    if (_tags.length >= maxTags) return toast(context, 'You can add up to $maxTags tags.');
    if (!_tags.any((x) => x.toLowerCase() == t.toLowerCase())) setState(() => _tags.add(t));
    _tag.clear();
  }

  @override
  Widget build(BuildContext context) {
    final a = AuthorApi.I;
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        final chapters = _id == null ? <Map<String, dynamic>>[] : a.chaptersOf(_id!);
        final fb = _id == null ? null : a.events.where((e) => e['ms_id'] == _id).toList();
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
              Row(children: [IconCircle(Icons.close_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text(widget.msId == null ? 'New story' : 'Edit story', style: FrText.display(size: 28))]),
              if (['revisions', 'rejected'].contains(a.ms(_id ?? '')?['status']) && fb != null && fb.isNotEmpty)
                Container(margin: const EdgeInsets.only(top: 14), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Editor feedback', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)), const SizedBox(height: 4), Text('${fb.first['note']}', style: FrText.body(size: 13, color: FrColors.ink))])),
              const SizedBox(height: 18),
              CoverPicker(title: _t.text.trim(), author: AppState.I.name, cover: _cover, onPicked: (id) => setState(() => _cover = id)),
              authLabel('Title'),
              TextField(controller: _t, maxLength: 120, textCapitalization: TextCapitalization.words, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'The name readers will remember', counterText: '')),
              authLabel('Genre'),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final g in authorGenres) FrChip(g, selected: _g == g, onTap: () => setState(() { _g = g; if (g == 'Erotic') _rating = '18+'; }))]),
              if (_g == 'Other') ...[const SizedBox(height: 10), TextField(controller: _other, maxLength: 40, decoration: const InputDecoration(hintText: 'Type your genre', counterText: ''))],
              authLabel('Age rating'),
              for (final r in ageRatings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: _g == 'Erotic' && r.$1 != '18+' ? null : () => setState(() => _rating = r.$1),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: (_g == 'Erotic' ? '18+' : _rating) == r.$1 ? FrColors.ink : FrColors.chip, borderRadius: BorderRadius.circular(14)),
                      child: Row(children: [Text(r.$2, style: FrText.body(size: 14, color: (_g == 'Erotic' ? '18+' : _rating) == r.$1 ? Colors.white : FrColors.ink, weight: FontWeight.w800)), const SizedBox(width: 10), Expanded(child: Text(r.$3, style: FrText.body(size: 12, color: (_g == 'Erotic' ? '18+' : _rating) == r.$1 ? Colors.white70 : FrColors.muted)))]),
                    ),
                  ),
                ),
              authLabel('Content warnings (optional)'),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final w in contentWarnings) FrChip(w, selected: _warn.contains(w), onTap: () => setState(() => _warn.contains(w) ? _warn.remove(w) : _warn.add(w)))]),
              authLabel('Tags (up to $maxTags)'),
              Row(children: [
                Expanded(child: TextField(controller: _tag, maxLength: 24, onSubmitted: _addTag, decoration: const InputDecoration(hintText: 'Type a tag and press add', counterText: ''))),
                const SizedBox(width: 8),
                IconCircle(Icons.add_rounded, onTap: _addTag),
              ]),
              if (_tags.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Wrap(spacing: 8, runSpacing: 8, children: [for (final t in _tags) Chip(label: Text('#$t'), onDeleted: () => setState(() => _tags.remove(t)), backgroundColor: FrColors.chip, side: BorderSide.none)])),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final t in suggestedTags.where((t) => !_tags.contains(t)).take(8)) ActionChip(label: Text(t, style: FrText.body(size: 11.5, color: FrColors.ink)), onPressed: () => _addTag(t), backgroundColor: Colors.white, side: const BorderSide(color: FrColors.line))]),
              authLabel('Blurb'),
              TextField(controller: _b, maxLines: 4, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Two or three lines that make someone tap Read', counterText: '')),
              const SizedBox(height: 6),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: _short, onChanged: (v) => setState(() => _short = v), title: Text('This is a short story', style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700)), subtitle: Text('Shown under Short Reads.', style: FrText.body(size: 12))),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _fan,
                onChanged: (v) async {
                  if (!v) {
                    setState(() { _fan = false; _fanOk = false; });
                    return;
                  }
                  final ok = await showFanRules(context);
                  if (!mounted) return;
                  setState(() { _fan = ok; _fanOk = ok; });
                  if (!ok) toast(context, 'Fan fiction can only be uploaded if you accept the guidelines.');
                },
                title: Text('This is fan fiction', style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700)),
                subtitle: Text('Shown under Fan Fiction on Discover. You must accept the fan fiction guidelines.', style: FrText.body(size: 12)),
              ),
              if (_fan) ...[
                authLabel('Original universe / source *'),
                TextField(controller: _fanUni, maxLength: 160, decoration: const InputDecoration(hintText: 'The book, show, game or world this is based on', counterText: '')),
                authLabel('Characters used'),
                TextField(controller: _fanChars, maxLength: 400, decoration: const InputDecoration(hintText: 'Main characters from the original work', counterText: '')),
              ],
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [const Icon(Icons.info_rounded, size: 18, color: FrColors.ink), const SizedBox(width: 8), Expanded(child: Text(_short ? 'Short stories must be uploaded in full. You can only apply for a contract after the entire story is written here.' : 'Write at least $contractMinWords words before you can apply for a contract.', style: FrText.body(size: 12, color: FrColors.ink)))]),
              ),
              const SizedBox(height: 26),
              Row(children: [Expanded(child: Text('Chapters', style: FrText.display(size: 22))), Text('${chapters.length}', style: FrText.display(size: 22, color: const Color(0xFFCFA7B6)))]),
              const SizedBox(height: 4),
              Text('Each chapter must be between 500 and 2,000 words. Add as many chapters as you like, one after another.', style: FrText.body(size: 12.5)),
              const SizedBox(height: 10),
              if (chapters.isNotEmpty)
                FrCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(children: [
                    for (final c in chapters)
                      ListTile(
                        onTap: () => _addChapter((c['n'] as num).toInt()),
                        leading: Text('${c['n']}'.padLeft(2, '0'), style: FrText.display(size: 19, color: const Color(0xFFCFA7B6))),
                        title: Text(((c['title'] ?? '') as String).isEmpty ? 'Chapter ${c['n']}' : c['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w700)),
                        subtitle: Text('${((c['words'] ?? (c['chars'] as num) / 6) as num).round()} words approx.', style: FrText.body(size: 11.5)),
                        trailing: const Icon(Icons.edit_outlined, size: 18, color: FrColors.muted),
                      ),
                  ]),
                ),
              const SizedBox(height: 10),
              PillButton(label: 'Upload full manuscript (.docx or .txt)', icon: Icons.upload_file_rounded, loading: _busy, onPressed: _import),
              const SizedBox(height: 10),
              PillButton(label: chapters.isEmpty ? 'Write chapter 1' : 'Add chapter ${chapters.length + 1}', icon: Icons.add_rounded, style: PillStyle.outline, onPressed: () => _addChapter()),
              const SizedBox(height: 26),
              PillButton(label: 'Apply for a contract', icon: Icons.send_rounded, loading: _busy, onPressed: _apply),
              const SizedBox(height: 10),
              PillButton(label: 'Save draft', style: PillStyle.outline, onPressed: _busy ? null : () => _save()),
              const SizedBox(height: 10),
              Text('Your story is reviewed by our editors before it goes live. You will be notified within 3–7 business days.', textAlign: TextAlign.center, style: FrText.body(size: 12)),
            ]),
          ),
        );
      },
    );
  }
}

// ───────────────────────────── Chapter editor ─────────────────────────────

class MsChapterEditor extends StatefulWidget {
  const MsChapterEditor({super.key, required this.msId, this.n});
  final String msId;
  final int? n;
  @override
  State<MsChapterEditor> createState() => _MsChapterEditorState();
}

class _MsChapterEditorState extends State<MsChapterEditor> {
  final _t = TextEditingController(), _b = TextEditingController();
  bool _busy = false, _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.n != null) {
      _loading = true;
      AuthorApi.I.chapter(widget.msId, widget.n!).then((v) {
        if (!mounted) return;
        if (v != null) {
          _t.text = v.$1;
          _b.text = v.$2;
        }
        setState(() => _loading = false);
      });
    }
    _b.addListener(() => setState(() {}));
  }

  Future<void> _save() async {
    final w = wordCount(_b.text);
    if (w < minWords) return toast(context, 'Chapters need at least 500 words. You have $w.');
    if (w > maxWords) return toast(context, 'Chapters cannot be longer than 2,000 words. Trim ${w - maxWords} words.');
    setState(() => _busy = true);
    final err = await AuthorApi.I.run('ms-chapter', {'id': widget.msId, if (widget.n != null) 'n': widget.n, 'title': _t.text.trim(), 'body': _b.text.trim()});
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return toast(context, err);
    Navigator.pop(context);
    toast(context, 'Chapter saved');
  }

  @override
  Widget build(BuildContext context) {
    final a = AuthorApi.I;
    final n = widget.n ?? a.chaptersOf(widget.msId).length + 1;
    final w = wordCount(_b.text);
    final ok = w >= minWords && w <= maxWords;
    final color = w == 0 ? FrColors.muted : (ok ? const Color(0xFF1E8E4F) : (w > maxWords ? const Color(0xFFB3261E) : const Color(0xFFC77700)));
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(children: [
              IconCircle(Icons.close_rounded, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 14),
              Expanded(child: Text('Chapter $n', style: FrText.display(size: 24))),
              SizedBox(width: 110, child: PillButton(label: 'Save', loading: _busy, onPressed: _loading ? null : _save)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text('${_fmt(w)} / ${_fmt(maxWords)} words', style: FrText.body(size: 12.5, color: color, weight: FontWeight.w800)), const Spacer(), Text(ok ? 'Good length' : (w > maxWords ? 'Too long' : 'Minimum 500'), style: FrText.body(size: 11.5, color: color, weight: FontWeight.w700))]),
              const SizedBox(height: 5),
              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: (w / maxWords).clamp(0, 1), minHeight: 5, color: color, backgroundColor: FrColors.chip)),
              const SizedBox(height: 6),
              Text('Words should be between 1k to 2k words. It shouldn\'t be longer than that.', style: FrText.body(size: 11.5)),
            ]),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
                : ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
                    TextField(controller: _t, maxLength: 120, textCapitalization: TextCapitalization.words, style: FrText.cover(size: 26, color: FrColors.ink), decoration: InputDecoration(hintText: 'Chapter title', hintStyle: FrText.cover(size: 26, color: const Color(0xFFD9B3C0)), counterText: '', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.zero)),
                    const Divider(color: FrColors.line, height: 24),
                    TextField(controller: _b, maxLines: null, minLines: 14, textCapitalization: TextCapitalization.sentences, style: FrText.body(size: 16, color: FrColors.ink, height: 1.7), decoration: const InputDecoration(hintText: 'Begin your chapter here. Aim for 500 to 2,000 words.', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.zero)),
                  ]),
          ),
        ]),
      ),
    );
  }

  String _fmt(int v) => v >= 1000 ? '${v ~/ 1000},${(v % 1000).toString().padLeft(3, '0')}' : '$v';
}

// ───────────────────────────── Book application ─────────────────────────────

class BookApplicationScreen extends StatefulWidget {
  const BookApplicationScreen({super.key, required this.msId});
  final String msId;
  @override
  State<BookApplicationScreen> createState() => _BookApplicationScreenState();
}

class _BookApplicationScreenState extends State<BookApplicationScreen> {
  final _legal = TextEditingController(), _phone = TextEditingController(), _addr = TextEditingController(), _idn = TextEditingController(), _outline = TextEditingController(), _chars = TextEditingController();
  String _idType = 'National ID', _dial = '+234', _ai = 'none';
  String? _idImage, _idName;
  Monetisation _m = Monetisation.free;
  double _free = 5;
  final _tier = TextEditingController(text: '2.99');
  bool _busy = false;
  static const _types = ['National ID', 'International Passport', "Driver's Licence", 'Voter Card'];
  static const _dials = ['+234', '+233', '+254', '+27', '+1', '+44', '+971', '+91'];

  @override
  void initState() {
    super.initState();
    final a = AuthorApi.I, k = a.kyc, m = a.ms(widget.msId);
    if (k != null) {
      _legal.text = (k['legal_name'] ?? '') as String;
      final p = (k['phone'] ?? '') as String;
      final byLen = [...world]..sort((a, b) => b.dial.length.compareTo(a.dial.length));
      final d = byLen.firstWhere((x) => p.startsWith('${x.dial} ') || p.startsWith(x.dial), orElse: () => const World('', '', '')).dial;
      if (d.isNotEmpty) _dial = d;
      _phone.text = d.isEmpty ? p : p.substring(d.length).trim();
      _addr.text = (k['address'] ?? '') as String;
      _idType = _types.contains(k['id_type']) ? k['id_type'] as String : _idType;
    }
    if (m != null) {
      _outline.text = (m['outline'] ?? '') as String;
      _chars.text = (m['characters'] ?? '') as String;
      _ai = (m['ai_use'] ?? 'none') as String;
      _m = Monetisation.values.firstWhere((x) => x.name == m['mono'], orElse: () => Monetisation.free);
      _free = ((m['free_chapters'] ?? 5) as num).toDouble().clamp(0, 20);
      _tier.text = (((m['tier_naira'] ?? 299) as num) / 100).toStringAsFixed(2);
    }
    for (final c in [_outline, _chars]) {
      c.addListener(() => setState(() {}));
    }
  }

  Future<void> _pickId() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1100, imageQuality: 70);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > 900000) return toast(context, 'That image is too large. Try a smaller one.');
      setState(() {
        _idImage = base64Encode(bytes);
        _idName = f.name;
      });
    } catch (_) {
      if (mounted) toast(context, 'Could not open your photos.');
    }
  }

  Future<void> _submit() async {
    final a = AuthorApi.I;
    final hasId = _idImage != null || a.kyc?['has_image'] == true;
    if (_legal.text.trim().length < 3 || _phone.text.trim().length < 6 || _addr.text.trim().length < 8 || _idn.text.trim().length < 5 && a.kyc == null) return toast(context, 'Fill in all your author information.');
    if (!hasId) return toast(context, 'Upload a photo of your ID card.');
    if (_outline.text.trim().length < 50) return toast(context, 'The plot outline needs at least 50 characters.');
    if (_chars.text.trim().length < 30) return toast(context, 'Describe your main characters (at least 30 characters).');
    setState(() => _busy = true);
    if (_idn.text.trim().length >= 5 || a.kyc == null) {
      final err = await a.run('kyc', {'legalName': _legal.text.trim(), 'phone': '$_dial ${_phone.text.trim()}', 'address': _addr.text.trim(), 'idType': _idType, 'idNumber': _idn.text.trim(), if (_idImage != null) 'idImage': _idImage});
      if (err != null) {
        if (mounted) {
          setState(() => _busy = false);
          toast(context, err);
        }
        return;
      }
    }
    final m = a.ms(widget.msId);
    final saved = await a.saveDraft({'id': widget.msId, 'title': m?['title'], 'genre': m?['genre'], 'blurb': m?['blurb'], 'tags': m?['tags'], 'mono': _m.name, 'free': _m == Monetisation.free ? 0 : _free.round(), 'tier': ((double.tryParse(_tier.text) ?? 2.99) * 100).round(), 'isShort': m?['is_short'] == true, 'fanfiction': m?['fanfiction'] == true, 'fanUniverse': m?['fan_universe'], 'fanChars': m?['fan_chars'], 'cover': m?['cover_asset'], 'outline': _outline.text.trim(), 'characters': _chars.text.trim(), 'aiUse': _ai});
    if (saved == null) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, a.error ?? 'Could not save.');
      }
      return;
    }
    final err = await a.run('ms-submit', {'id': widget.msId});
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return toast(context, err);
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, size: 48, color: Color(0xFF1E8E4F)),
        title: const Text('Application sent'),
        content: const Text('Our editorial team will review your application. You will be notified within 3–7 business days.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Done'))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Widget _sec(int n, String title, String sub, List<Widget> kids) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: FrColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(color: FrColors.blush, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
            child: Row(children: [CircleAvatar(radius: 14, backgroundColor: FrColors.ink, child: Text('$n', style: FrText.body(size: 13, color: Colors.white, weight: FontWeight.w800))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: FrText.display(size: 19)), Text(sub, style: FrText.body(size: 11.5))]))]),
          ),
          Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: kids)),
        ]),
      );

  Widget _ai1(String v, String t, String sub) => GestureDetector(
        onTap: () => setState(() => _ai = v),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: _ai == v ? FrColors.chip : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _ai == v ? FrColors.ink : FrColors.line)),
          child: Row(children: [Icon(_ai == v ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: FrColors.ink), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w800)), Text(sub, style: FrText.body(size: 11.5))]))]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = AuthorApi.I;
    final chapters = a.chaptersOf(widget.msId);
    final words = chapters.fold<int>(0, (x, c) => x + ((c['words'] ?? (c['chars'] as num) / 6) as num).round());
    final kycDone = a.kyc != null;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Book Application', style: FrText.display(size: 26)))]),
          const SizedBox(height: 4),
          Text('Complete your book application to get it reviewed for publishing.', style: FrText.body(size: 12.5)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: FrColors.blush, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [const CircleAvatar(radius: 20, backgroundColor: FrColors.ink, child: Icon(Icons.check_rounded, color: Colors.white)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${chapters.length} Chapter${chapters.length == 1 ? '' : 's'} Uploaded', style: FrText.display(size: 17)), Text('Your book has ${chapters.length} chapter${chapters.length == 1 ? '' : 's'} with about ${words.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')} words.', style: FrText.body(size: 11.5))]))]),
          ),
          const SizedBox(height: 14),
          _sec(1, 'Author Information', 'Please provide your accurate personal details.', [
            authLabel('Legal Name *'),
            TextField(controller: _legal, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'As it appears on your ID')),
            authLabel('Email Address *'),
            TextField(controller: TextEditingController(text: AppState.I.email), readOnly: true, decoration: const InputDecoration(suffixIcon: Icon(Icons.lock_outline_rounded, size: 18))),
            authLabel('Phone Number *'),
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: FrColors.line)), child: InkWell(onTap: () async { final w = await pickWorld(context, title: 'Country code', dial: true); if (w != null) setState(() => _dial = w.dial); }, child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(world.where((w) => w.dial == _dial).map((w) => w.flag).firstOrNull ?? '🌍', style: const TextStyle(fontSize: 20)), const SizedBox(width: 6), Text(_dial, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w700)), const Icon(Icons.arrow_drop_down_rounded)])))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: '812 345 6789'))),
            ]),
            authLabel('Home Address *'),
            TextField(controller: _addr, maxLines: 2, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Street, city, country')),
            authLabel('Govt ID Card *'),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final t in _types) FrChip(t, selected: _idType == t, onTap: () => setState(() => _idType = t))]),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _pickId,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(color: FrColors.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: FrColors.orchid.withValues(alpha: .5))),
                child: Column(children: [
                  Icon(_idImage != null || a.kyc?['has_image'] == true ? Icons.check_circle_rounded : Icons.cloud_upload_rounded, color: FrColors.ink, size: 28),
                  const SizedBox(height: 4),
                  Text(_idImage != null ? 'Selected: ${_idName ?? 'ID photo'}' : (a.kyc?['has_image'] == true ? 'ID card on file (tap to replace)' : 'Upload ID Card'), style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
                  Text('JPG or PNG. Stored privately and seen only by Fictiva Read admins.', textAlign: TextAlign.center, style: FrText.body(size: 11)),
                ]),
              ),
            ),
            authLabel(kycDone ? 'ID Number (leave blank to keep the one on file)' : 'ID Number *'),
            TextField(controller: _idn, decoration: const InputDecoration(hintText: 'e.g. NG1234567890')),
          ]),
          _sec(2, 'Book Details', 'Tell us more about your book.', [
            authLabel('Plot Outline *'),
            TextField(controller: _outline, maxLines: 6, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Briefly describe your story\'s plot, main conflict and resolution...')),
            authLabel('Characterisation *'),
            TextField(controller: _chars, maxLines: 6, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Describe your main characters, their personalities and roles...')),
          ]),
          _sec(3, 'Reader Access', 'How will readers access your book?', [
            Text('Once published, changes follow a protected 14-day process so existing readers are never caught out.', style: FrText.body(size: 12)),
            const SizedBox(height: 10),
            for (final (mo, icon, sub) in [(Monetisation.free, Icons.lock_open_rounded, 'Every chapter is open to everyone.'), (Monetisation.coins, Icons.toll_rounded, 'Paid chapters cost $chapterCoins ZUBA each, the same for every story.'), (Monetisation.tier, Icons.workspace_premium_rounded, 'Readers pay monthly for the whole story.')])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _m = mo),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: _m == mo ? FrColors.ink : Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _m == mo ? FrColors.ink : FrColors.line)),
                    child: Row(children: [
                      Icon(icon, color: _m == mo ? Colors.white : FrColors.ink),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(monoName(mo), style: FrText.body(size: 15, color: _m == mo ? Colors.white : FrColors.ink, weight: FontWeight.w800)), Text(sub, style: FrText.body(size: 12, color: _m == mo ? Colors.white70 : FrColors.muted))])),
                      Icon(_m == mo ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: _m == mo ? Colors.white : const Color(0xFFCFA7B6)),
                    ]),
                  ),
                ),
              ),
            if (_m != Monetisation.free) ...[
              authLabel('Free chapters: ${_free.round()}'),
              Slider(value: _free, min: 0, max: 20, divisions: 20, onChanged: (v) => setState(() => _free = v)),
            ],
            if (_m == Monetisation.tier) ...[authLabel('Price for 30 days (US dollars)'), TextField(controller: _tier, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(prefixText: '\$ '))],
          ]),
          _sec(4, 'AI Disclosure', 'Please confirm the nature of your book\'s content.', [
            _ai1('assisted', 'Book is AI assisted?', 'This book was written or significantly aided by AI tools.'),
            _ai1('generated', 'AI Generated content?', 'This book contains AI-generated content (e.g. images, text).'),
            _ai1('none', 'Original with no AI?', 'This book is 100% original human work.'),
          ]),
          PillButton(label: 'Submit Book Application', icon: Icons.send_rounded, loading: _busy, onPressed: _submit),
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(14)), child: Row(children: [const Icon(Icons.info_rounded, size: 18, color: FrColors.ink), const SizedBox(width: 8), Expanded(child: Text('Our editorial team will review your application. You\'ll be notified within 3–7 business days.', style: FrText.body(size: 11.5, color: FrColors.ink)))])),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Submission status ─────────────────────────────

class SubmissionStatusScreen extends StatelessWidget {
  const SubmissionStatusScreen({super.key, required this.msId});
  final String msId;
  @override
  Widget build(BuildContext context) {
    final a = AuthorApi.I;
    final m = a.ms(msId);
    final ev = a.events.where((e) => e['ms_id'] == msId).toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Submission', style: FrText.display(size: 26)))]),
          const SizedBox(height: 16),
          Text((m?['title'] ?? '') as String, style: FrText.display(size: 24)),
          const SizedBox(height: 6),
          Text(statusLabel((m?['status'] ?? '') as String), style: FrText.body(size: 14, color: FrColors.orchid, weight: FontWeight.w800)),
          const SizedBox(height: 14),
          FrCard(child: Text(m?['status'] == 'rejected' ? 'The editors could not accept this story. See their note below.' : 'The editors are reviewing your story. You cannot change it while it is in review. We will notify you of every update.', style: FrText.body(size: 13, color: FrColors.ink))),
          const SizedBox(height: 18),
          Text('Updates', style: FrText.display(size: 20)),
          const SizedBox(height: 8),
          if (ev.isEmpty) Text('No updates yet.', style: FrText.body(size: 13)),
          for (final e in ev) FrCard(margin: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${e['note']}', style: FrText.body(size: 13.5, color: FrColors.ink)), const SizedBox(height: 4), Text(ago(DateTime.tryParse('${e['created_at']}') ?? DateTime.now()), style: FrText.body(size: 11))])),
        ]),
      ),
    );
  }
}


/// Shows the fan fiction rules. Returns true only when the writer taps "I accept".
Future<bool> showFanRules(BuildContext context) async {
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (d) => AlertDialog(
      title: Text('Fan fiction guidelines', style: FrText.display(size: 22)),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: Scrollbar(child: SingleChildScrollView(child: SelectableText(fanRules, style: FrText.body(size: 13, color: FrColors.ink)))),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text("No, I don't", style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700))),
        FilledButton(onPressed: () => Navigator.pop(d, true), style: FilledButton.styleFrom(backgroundColor: FrColors.plum), child: const Text('I accept')),
      ],
    ),
  );
  return r == true;
}
