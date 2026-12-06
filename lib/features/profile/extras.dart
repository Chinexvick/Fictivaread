import 'package:flutter/material.dart';
import '../growth/growth.dart';
import '../../core/pay_flow.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/fr_logo.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../discover/streak_card.dart';
import 'wallet_screen.dart';

/// Page frame used by the profile sub-screens.
class SubPage extends StatelessWidget {
  const SubPage(this.title, {super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 30)});
  final String title;
  final List<Widget> children;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, style: FrText.display(size: 22)), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context))),
        body: ListenableBuilder(listenable: AppState.I, builder: (_, _) => ListView(padding: padding, children: children)),
      );
}

Widget _hero({required IconData icon, required String big, required String label, String? sub}) => Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FrColors.plumDeep, FrColors.plum, Color(0xFFB02A5C)])),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: FrText.body(size: 13, color: Colors.white70)),
            Text(big, style: FrText.display(size: 44, color: Colors.white)),
            if (sub != null) Text(sub, style: FrText.body(size: 12, color: Colors.white70)),
          ]),
        ),
        Container(width: 64, height: 64, decoration: const BoxDecoration(color: Colors.white12, shape: BoxShape.circle), child: Icon(icon, color: FrColors.gold, size: 32)),
      ]),
    );

Widget _go(String label, VoidCallback? onTap, {bool done = false}) => GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(color: done ? FrColors.chip : (onTap == null ? const Color(0xFFE9DDE1) : FrColors.orchid), borderRadius: BorderRadius.circular(30)),
        child: Text(label, style: FrText.body(size: 12.5, color: done ? FrColors.muted : Colors.white, weight: FontWeight.w700)),
      ),
    );

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return SubPage('Earn Rewards', padding: const EdgeInsets.only(bottom: 30), children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _hero(icon: Icons.card_giftcard_rounded, big: '${s.bonus}', label: 'Bonus ZUBA', sub: 'Bonus ZUBA are spent before your paid ZUBA.')),
      const StreakCard(),
      Padding(padding: const EdgeInsets.fromLTRB(16, 24, 16, 10), child: Text('Daily tasks', style: FrText.display(size: 21))),
      for (final e in AppState.tasks.entries)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: FrCard(
            child: Row(children: [
              Container(width: 42, height: 42, decoration: const BoxDecoration(color: FrColors.chip, shape: BoxShape.circle), child: Icon(e.value.$5 > 0 ? Icons.diamond_rounded : Icons.toll_rounded, color: e.value.$5 > 0 ? const Color(0xFF1AA7C4) : FrColors.plum, size: 21)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.value.$1, style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600)),
                  Text('${e.value.$4 > 0 ? '+${e.value.$4} bonus coins' : '+${e.value.$5} gem'} · ${(s.daily[e.value.$2] ?? 0).clamp(0, e.value.$3)}/${e.value.$3}', style: FrText.body(size: 12)),
                ]),
              ),
              if (s.taskClaimed(e.key))
                _go('Claimed', null, done: true)
              else if (s.taskDone(e.key))
                _go('Claim', () async {
                  if (!gate(context)) return;
                  final err = await s.claimTask(e.key);
                  if (context.mounted) toast(context, err ?? 'Reward added to your wallet');
                })
              else
                _go('To do', null),
            ]),
          ),
        ),
      const ServerTasks(),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 0), child: Text('Tasks reset every day at midnight (GMT).', style: FrText.body(size: 12))),
    ]);
  }
}

class GemsScreen extends StatelessWidget {
  const GemsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return SubPage('Gems', children: [
      _hero(icon: Icons.diamond_rounded, big: '${s.gems}', label: 'Gems left', sub: '1 gem = 10 bonus ZUBA'),
      const SizedBox(height: 18),
      Text('How to get gems', style: FrText.display(size: 21)),
      const SizedBox(height: 10),
      FrCard(child: Row(children: [const Icon(Icons.menu_book_rounded, color: FrColors.plum), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Reading task  +1', style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600)), Text('Read 10 chapters in a day, then claim it under Earn Rewards.', style: FrText.body(size: 12))])), _go('Go', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardsScreen())))])),
      const SizedBox(height: 10),
      FrCard(child: Row(children: [const ZubaIcon(color: FrColors.plum), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Top up  +3', style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600)), Text('Every top-up of any size adds 3 gems.', style: FrText.body(size: 12))])), _go('Top up', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())))])),
      const SizedBox(height: 22),
      Text('Buy gems with ZUBA', style: FrText.display(size: 21)),
      const SizedBox(height: 10),
      for (final n in const [1, 5, 10])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FrCard(
            child: Row(children: [
              const Icon(Icons.diamond_rounded, color: Color(0xFF1AA7C4)),
              Text('  $n', style: FrText.body(size: 15, color: FrColors.text, weight: FontWeight.w700)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Icon(Icons.arrow_forward_rounded, size: 18, color: FrColors.muted)),
              Expanded(child: Text('${n * ((s.cfg['gemCost'] ?? 10) as num).toInt()} ZUBA', style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600))),
              _go('Buy', () async {
                if (!gate(context)) return;
                final r = await s.api('buy-gems', {'gems': n});
                if (!context.mounted) return;
                toast(context, r == null ? (s.lastError ?? 'You need more ZUBA.') : '$n gem${n == 1 ? '' : 's'} added');
                if (r != null) s.refresh();
              }),
            ]),
          ),
        ),
      const SizedBox(height: 22),
      Text('Exchange', style: FrText.display(size: 21)),
      const SizedBox(height: 10),
      for (final n in const [1, 5, 10])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FrCard(
            child: Row(children: [
              const Icon(Icons.diamond_rounded, color: Color(0xFF1AA7C4)),
              Text('  $n', style: FrText.body(size: 15, color: FrColors.text, weight: FontWeight.w700)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Icon(Icons.arrow_forward_rounded, size: 18, color: FrColors.muted)),
              Expanded(child: Text('${n * 10} bonus ZUBA', style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600))),
              _go('Exchange', s.gems < n
                  ? null
                  : () async {
                      if (!gate(context)) return;
                      final err = await s.exchangeGems(n);
                      if (context.mounted) toast(context, err ?? '${n * 10} bonus ZUBA added');
                    }),
            ]),
          ),
        ),
    ]);
  }
}

class VipScreen extends StatelessWidget {
  const VipScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final claimed = (s.daily['claim:vip'] ?? 0) > 0;
    return SubPage('Subscription Centre', children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E0710), FrColors.plumDeep, FrColors.plum])),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.workspace_premium_rounded, color: FrColors.gold, size: 30), const SizedBox(width: 8), Text('Fictiva VIP', style: FrText.display(size: 28, color: FrColors.gold))]),
          const SizedBox(height: 6),
          Text(s.vip ? 'Active until ${s.vipUntil!.day}/${s.vipUntil!.month}/${s.vipUntil!.year}' : 'More reading for less. Cancel any time.', style: FrText.body(size: 13, color: Colors.white70)),
          const SizedBox(height: 18),
          for (final (icon, t) in const [(Icons.toll_rounded, '30 bonus ZUBA every day (900 a month)'), (Icons.verified_rounded, 'VIP badge on your profile'), (Icons.card_giftcard_rounded, 'Extra gifts in weekly challenges'), (Icons.support_agent_rounded, 'Priority customer support')])
            Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [Icon(icon, color: FrColors.gold, size: 19), const SizedBox(width: 10), Expanded(child: Text(t, style: FrText.body(size: 13.5, color: Colors.white)))])),
        ]),
      ),
      const SizedBox(height: 16),
      if (s.vip)
        PillButton(
          label: claimed ? 'Today\'s 30 bonus ZUBA claimed' : 'Claim today\'s 30 bonus ZUBA',
          icon: Icons.toll_rounded,
          onPressed: claimed
              ? null
              : () async {
                  final err = await s.claimVipDaily();
                  if (context.mounted) toast(context, err ?? '30 bonus ZUBA added');
                },
        ),
      const SizedBox(height: 10),
      PillButton(label: 'Short Story Membership', style: PillStyle.outline, icon: Icons.menu_book_rounded, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShortMembershipScreen()))),
      const SizedBox(height: 10),
      PillButton(
        label: s.vip ? 'Extend 30 days · ${naira((s.cfg['vipNgn'] ?? 0) as num)}' : 'Join VIP · ${naira((s.cfg['vipNgn'] ?? 0) as num)} a month',
        style: s.vip ? PillStyle.outline : PillStyle.dark,
        icon: Icons.workspace_premium_rounded,
        onPressed: () async {
          if (!gate(context)) return;
          final ok = await payFlow(context, {'kind': 'vip'});
          if (ok && context.mounted) toast(context, 'VIP is active. Enjoy!');
        },
      ),
      const SizedBox(height: 10),
      Text('Pay securely with card, bank transfer or USSD through Paga. VIP switches on as soon as your payment is confirmed.', style: FrText.body(size: 12)),
    ]);
  }
}

class WaitFreeScreen extends StatelessWidget {
  const WaitFreeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final books = s.books.where((b) => b.mono == Monetisation.coins && s.nextLocked(b) != null && (s.inLibrary(b) || s.progress.containsKey(b.id))).toList();
    return SubPage('Wait For Free Chapter', children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(18)), child: Row(children: [const Icon(Icons.lock_clock_outlined, color: FrColors.plum), const SizedBox(width: 12), Expanded(child: Text('Every 23 hours you can open one locked chapter in each ZUBA story for free. No ZUBA needed.', style: FrText.body(size: 12.5, color: FrColors.text)))])),
      const SizedBox(height: 14),
      if (books.isEmpty) const EmptyState(Icons.lock_clock_outlined, 'No stories waiting', 'Add a ZUBA story to your library and its free chapters will show up here.'),
      for (final b in books)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FrCard(
            padding: const EdgeInsets.all(12),
            onTap: () => openBook(context, b),
            child: Row(children: [
              Cover.book(b, width: 50, shadow: false),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w700)), Text('Next: Chapter ${s.nextLocked(b)}', style: FrText.body(size: 12)), if (s.waitReadyAt(b) != null) Text('Ready in ${_left(s.waitReadyAt(b)!)}', style: FrText.body(size: 12, color: FrColors.orchid, weight: FontWeight.w600))])),
              _go('Unlock free', s.waitReadyAt(b) != null
                  ? null
                  : () async {
                      if (!gate(context)) return;
                      final ch = s.nextLocked(b);
                      final err = await s.waitFree(b);
                      if (context.mounted) toast(context, err ?? 'Chapter $ch unlocked for free');
                    }),
            ]),
          ),
        ),
    ]);
  }

  static String _left(DateTime t) {
    final d = t.difference(DateTime.now());
    return d.inHours > 0 ? '${d.inHours}h ${d.inMinutes % 60}m' : '${d.inMinutes + 1}m';
  }
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});
  static const langs = [('English', true), ('Français', false), ('Yorùbá', false), ('Igbo', false), ('Hausa', false), ('Kiswahili', false)];
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return SubPage('Language', children: [
      FrCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          for (final (l, ready) in langs)
            ListTile(
              title: Text(l, style: FrText.body(size: 15, color: ready ? FrColors.text : FrColors.muted, weight: FontWeight.w600)),
              subtitle: ready ? null : Text('Coming soon', style: FrText.body(size: 11.5)),
              trailing: s.language == l ? const Icon(Icons.check_circle_rounded, color: FrColors.plum) : null,
              onTap: () => ready ? s.setLanguage(l) : toast(context, '$l is coming soon. The app is in English for now.'),
            ),
        ]),
      ),
    ]);
  }
}

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final started = s.books.where((b) => s.progress.containsKey(b.id)).toList();
    final finished = started.where((b) => s.progress[b.id]! >= b.chapters).length;
    final byGenre = <String, int>{};
    for (final b in started) {
      byGenre[b.genre] = (byGenre[b.genre] ?? 0) + s.progress[b.id]!;
    }
    final top = byGenre.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final max = top.isEmpty ? 1 : top.first.value;
    Widget box(String v, String l, IconData i) => Expanded(child: FrCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(i, color: FrColors.plum, size: 22), const SizedBox(height: 8), Text(v, style: FrText.display(size: 26)), Text(l, style: FrText.body(size: 11.5))])));
    return SubPage('Reading Statistics', children: [
      Row(children: [box('${s.chaptersRead > 0 ? s.chaptersRead : s.progress.values.fold<int>(0, (a, b) => a + b)}', 'Chapters read', Icons.menu_book_rounded), const SizedBox(width: 10), box('${started.length}', 'Stories started', Icons.auto_stories_rounded)]),
      const SizedBox(height: 10),
      Row(children: [box('$finished', 'Stories finished', Icons.done_all_rounded), const SizedBox(width: 10), box('${s.streak}', 'Day streak (best ${s.bestStreak > s.streak ? s.bestStreak : s.streak})', Icons.local_fire_department_rounded)]),
      const SizedBox(height: 22),
      Text('What you read most', style: FrText.display(size: 21)),
      const SizedBox(height: 10),
      if (top.isEmpty) FrCard(child: Text('Start a story and your favourite genres will show up here.', style: FrText.body(size: 13))),
      for (final e in top.take(6))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(e.key, style: FrText.body(size: 13.5, color: FrColors.text, weight: FontWeight.w600))), Text('${e.value} chapters', style: FrText.body(size: 12))]),
            const SizedBox(height: 5),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: e.value / max, minHeight: 8, backgroundColor: FrColors.chip, color: FrColors.plum)),
          ]),
        ),
    ]);
  }
}

class MyReviewsScreen extends StatelessWidget {
  const MyReviewsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final items = [
      for (final r in s.myReviews) (s.books.where((b) => b.id == r.$1).firstOrNull, r.$2, r.$3),
      if (s.token == null) for (final e in s.localReviews.entries) for (final r in e.value.where((r) => r.mine)) (s.books.where((b) => b.id == e.key).firstOrNull, r.rating, r.body),
    ].where((e) => e.$1 != null).toList();
    return SubPage('My Reviews', children: [
      if (items.isEmpty) const EmptyState(Icons.rate_review_outlined, 'No reviews yet', 'Rate a story from its page and your reviews will be kept here.'),
      for (final (b, rating, body) in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FrCard(
            padding: const EdgeInsets.all(12),
            onTap: () => openBook(context, b!),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Cover.book(b!, width: 46, shadow: false),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w700)), const SizedBox(height: 3), Stars(rating, size: 15), if (body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(body, style: FrText.body(size: 12.5, color: FrColors.text)))])),
            ]),
          ),
        ),
    ]);
  }
}

class MyCommentsScreen extends StatelessWidget {
  const MyCommentsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final items = s.token != null
        ? [for (final c in s.myComments) (s.posts.where((p) => p.id == c.$1).firstOrNull, c.$2)]
        : [for (final p in s.posts) for (final c in p.comments.where((c) => c.startsWith('${s.name}: '))) (p as Post?, c.substring(s.name.length + 2))];
    return SubPage('My Comments', children: [
      if (items.isEmpty) const EmptyState(Icons.chat_bubble_outline_rounded, 'No comments yet', 'Join a conversation in the Community and your comments will be kept here.'),
      for (final (p, body) in items.reversed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FrCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(body, style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w500)), if (p != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('On ${p.author}\'s post: ${p.body}', maxLines: 2, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12)))])),
        ),
    ]);
  }
}

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});
  static const faq = [
    ('What are ZUBA and bonus ZUBA?', 'ZUBA unlock paid chapters and are bought in the wallet. Bonus ZUBA are free ZUBA you earn from check-ins, tasks and gems. Bonus ZUBA are always spent first.'),
    ('What is a Tier story?', 'A Tier story is read by monthly subscription to that one book. You pay once and read every chapter for 30 days. We remind you before it ends.'),
    ('What is Wait For Free?', 'Every 23 hours you can open one locked chapter in each ZUBA story without paying.'),
    ('Do I keep chapters I unlocked?', 'Yes. A chapter you unlock stays yours, even if the author later changes how the story is sold.'),
    ('How do I publish a story?', 'Open Profile, then Author Centre, then Create New Book.'),
  ];
  @override
  Widget build(BuildContext context) => SubPage('Customer Support', children: [
        FrCard(
          child: Row(children: [
            Container(width: 46, height: 46, decoration: const BoxDecoration(color: FrColors.chip, shape: BoxShape.circle), child: const Icon(Icons.support_agent_rounded, color: FrColors.plum)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Email us', style: FrText.body(size: 14.5, color: FrColors.text, weight: FontWeight.w700)), Text('info@fictivaread.com', style: FrText.body(size: 13))])),
            _go('Copy', () {
              Clipboard.setData(ClipboardData(text: '${s_cfg()}'));
              toast(context, 'Email address copied');
            }),
          ]),
        ),
        if (AppState.I.memberId.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Include your member ID ${AppState.I.memberId} so we can find your account quickly.', style: FrText.body(size: 12))),
        const SizedBox(height: 20),
        Text('Common questions', style: FrText.display(size: 21)),
        const SizedBox(height: 8),
        for (final (q, a) in faq)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(tilePadding: EdgeInsets.zero, iconColor: FrColors.plum, collapsedIconColor: FrColors.muted, title: Text(q, style: FrText.body(size: 14, color: FrColors.text, weight: FontWeight.w600)), childrenPadding: const EdgeInsets.only(bottom: 12), children: [Align(alignment: Alignment.centerLeft, child: Text(a, style: FrText.body(size: 13)))]),
          ),
      ]);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.onSignOut, required this.onDelete});
  final VoidCallback onSignOut, onDelete;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _push = true;
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    void go(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    Widget row(String t, {String? value, VoidCallback? onTap, Widget? trailing, Color? color}) => ListTile(
          onTap: onTap,
          title: Text(t, style: FrText.body(size: 15, color: color ?? FrColors.text, weight: FontWeight.w500)),
          trailing: trailing ?? Row(mainAxisSize: MainAxisSize.min, children: [if (value != null) Text(value, style: FrText.body(size: 13)), const Icon(Icons.chevron_right_rounded, color: FrColors.muted)]),
        );
    return SubPage('Settings', children: [
      FrCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          row('Language Setting', value: s.language, onTap: () => go(const LanguageScreen())),
          row('Show 18+ stories', trailing: Switch(value: s.adultOk, activeThumbColor: FrColors.plum, onChanged: (v) async {
            if (v) {
              final yes = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Confirm you are 18 or older'), content: const Text('18+ stories contain mature themes. Only turn this on if you are an adult.'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('I am 18 or older'))]));
              if (yes != true) return;
            }
            if (!gate(context)) return;
            final r = await s.api('set-adult', {'adult': v});
            if (r != null) {
              s.adultOk = v;
              await s.refresh();
              setState(() {});
            }
          })),
          row('Push Notifications', trailing: Switch(value: _push, activeThumbColor: FrColors.plum, onChanged: (v) => setState(() => _push = v))),
          row('Clear Cache', trailing: _go('Clean', () {
            PaintingBinding.instance.imageCache.clear();
            toast(context, 'Cache cleared');
          })),
          row('Community Guidelines', onTap: () => _sheet(context, 'Community guidelines', const ['Be respectful. No hate, harassment or threats.', 'No spam, scams or misleading links.', 'Mark spoilers so others can enjoy the story.', 'Respect authors\' work. Never repost it without permission.', 'Report posts that break these rules. We review every report.'])),
          row('Terms and Policy', onTap: () => _sheet(context, 'Terms and policy', const ['You own the stories you publish. You give Fictiva Read permission to display them to readers.', 'ZUBA, bonus ZUBA and gems have no cash value and cannot be transferred.', 'Unlocked chapters stay available to you for as long as your account exists.', 'We store your email, profile and reading activity to run the service, and never sell them.', 'You can delete your account and data at any time from Settings.'])),
          row('About Fictiva Read', onTap: () => showModalBottomSheet(context: context, builder: (_) => Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 34), child: Column(mainAxisSize: MainAxisSize.min, children: [const FrLogo(size: 40), const SizedBox(height: 10), Text('Stories worth staying up for.', style: FrText.display(size: 22)), const SizedBox(height: 8), Text('A home for readers and the authors they love. Read free and premium stories, follow writers, join the conversation and publish your own.', textAlign: TextAlign.center, style: FrText.body(size: 13.5)), const SizedBox(height: 12), Text('Version 1.0.0', style: FrText.body(size: 12))])))),
        ]),
      ),
      if (!s.guest) ...[
        const SizedBox(height: 14),
        FrCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [row('Sign out', onTap: widget.onSignOut), row('Delete account', color: const Color(0xFFD7263D), onTap: widget.onDelete)]),
        ),
      ],
    ]);
  }

  static void _sheet(BuildContext c, String title, List<String> lines) => showModalBottomSheet(
        context: c,
        builder: (_) => ListView(padding: const EdgeInsets.fromLTRB(22, 0, 22, 30), shrinkWrap: true, children: [
          Text(title, style: FrText.display(size: 24)),
          const SizedBox(height: 12),
          for (final (i, l) in lines.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 24, height: 24, alignment: Alignment.center, decoration: const BoxDecoration(color: FrColors.ink, shape: BoxShape.circle), child: Text('${i + 1}', style: FrText.body(size: 11.5, color: Colors.white, weight: FontWeight.w700))), const SizedBox(width: 12), Expanded(child: Text(l, style: FrText.body(size: 13.5, color: FrColors.text)))]),
            ),
        ]),
      );
}

String s_cfg() => '${AppState.I.cfg['supportEmail'] ?? 'info@fictivaread.com'}';
