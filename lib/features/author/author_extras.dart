import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/pill_button.dart';
import '../../state/app_state.dart';
import 'author_api.dart';
import 'contract_sign.dart';

const slotLabels = {
  'trending': 'Trending Now', 'best': 'Best of All', 'new': 'New Releases', 'popular': 'Popular This Week', 'favourites': "Readers' Favourites", 'completed': 'Completed Stories',
  'rising': 'Rising Stars', 'mostread': 'Most Read', 'spotlight': 'New Authors Spotlight', 'aotw': 'Author of the Week', 'debut': 'Debut Stories', 'underrated': 'Underrated Authors',
  'risingauthors': 'Rising Authors', 'knowauthors': 'Authors You Should Know', 'freshly': 'Freshly Discovered', 'featured': 'Featured Stories', 'editors': "Editor's Picks",
  'gems': 'Hidden Gems', 'exclusive': 'Exclusive Stories', 'challenge': "This Week's Challenge",
};

class _Page extends StatefulWidget {
  const _Page(this.title, this.builder);
  final String title;
  final List<Widget> Function(BuildContext) builder;
  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    AuthorApi.I.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([AuthorApi.I, AppState.I]),
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: AuthorApi.I.refresh,
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
                Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text(widget.title, style: FrText.display(size: 28)))]),
                const SizedBox(height: 16),
                ...widget.builder(context),
              ]),
            ),
          ),
        ),
      );
}

class ContractsScreen extends StatelessWidget {
  const ContractsScreen({super.key});
  static String _left(dynamic d) {
    final t = DateTime.tryParse('$d')?.toLocal();
    if (t == null) return '';
    final n = t.difference(DateTime.now()).inDays + 1;
    return n < 0 ? 'deadline passed' : n == 0 ? 'last day to sign' : '$n days left to sign';
  }

  static String _label(String s, [bool offer = false]) => switch (s) {
        'offered' => offer ? 'OFFER: YOUR ANSWER' : 'READ AND SIGN',
        'offer_accepted' => 'OFFER ACCEPTED',
        'accepted' => 'ACTIVE',
        'negotiating' => 'CHANGES REQUESTED',
        'lapsed' => 'DEADLINE PASSED',
        _ => s.toUpperCase(),
      };

  Future<void> _change(BuildContext context, AuthorApi a, Map c) async {
    final ctl = TextEditingController();
    final msg = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Request changes'),
        content: TextField(controller: ctl, maxLines: 5, maxLength: 1500, decoration: const InputDecoration(hintText: 'Tell the editors what you would like changed')),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(d, ctl.text.trim()), child: const Text('Send'))],
      ),
    );
    if (msg == null || msg.isEmpty) return;
    final err = await a.run('contract-change', {'id': c['id'], 'message': msg});
    if (context.mounted) toast(context, err ?? 'Your request was sent to the editors');
  }

  @override
  Widget build(BuildContext context) => _Page('Contracts', (context) {
        final a = AuthorApi.I;
        if (a.contracts.isEmpty) return [FrCard(child: EmptyState(Icons.handshake_outlined, 'No contracts yet', 'When the editors love your story they send an offer here. If you accept it, they send the full contract for you to read and sign.'))];
        return [
          for (final c in a.contracts)
            FrCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${c['title']}', style: FrText.display(size: 19))),
                  Text(_label('${c['status']}', c['phase'] == 'offer'), style: FrText.body(size: 10.5, color: c['status'] == 'accepted' || c['status'] == 'offer_accepted' ? const Color(0xFF1E8E4F) : FrColors.orchid, weight: FontWeight.w800)),
                ]),
                if (c['number'] != null) Text('${c['number']}  ·  version ${c['version'] ?? 1}', style: FrText.body(size: 11.5, color: FrColors.ink.withOpacity(.55))),
                const SizedBox(height: 4),
                Text(switch (c['kind']) { 'free' => 'Free contract: readers read every chapter free', 'coins' => 'ZUBA contract: ${c['free_chapters'] ?? 3} free chapters, then ZUBA per chapter', 'tier' => 'Tier contract: ${usd(((c['tier_cents'] ?? 0) as num))} per month subscription', _ => '${c['kind']} contract' }, style: FrText.body(size: 12.5, color: FrColors.ink.withOpacity(.7))),
                if (c['status'] == 'offer_accepted') Padding(padding: const EdgeInsets.only(top: 6), child: Text('You accepted this offer. Our editors will send the full contract here for you to read and sign.', style: FrText.body(size: 12.5, color: const Color(0xFF1E8E4F), weight: FontWeight.w700))),
                if (c['status'] == 'offered' && c['deadline'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_left(c['deadline']), style: FrText.body(size: 12, color: FrColors.orchid, weight: FontWeight.w700))),
                if (c['status'] == 'accepted' && c['expires_at'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Runs until ${'${c['expires_at']}'.substring(0, 10)}', style: FrText.body(size: 12, color: FrColors.ink.withOpacity(.7)))),
                if (c['status'] == 'negotiating') Padding(padding: const EdgeInsets.only(top: 6), child: Text('You asked: ${c['negotiation'] ?? ''}\nThe editors are reviewing it and will send a revised version.', style: FrText.body(size: 12.5, color: FrColors.ink))),
                if (c['end_reason'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Ended: ${c['end_reason']}', style: FrText.body(size: 12.5, color: FrColors.ink))),
                const SizedBox(height: 8),
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    initiallyExpanded: c['status'] == 'offered' && c['phase'] != 'offer',
                    title: Text(c['phase'] == 'offer' ? 'Read the offer' : 'Read the full contract', style: FrText.body(size: 13.5, weight: FontWeight.w700)),
                    children: [c['phase'] == 'offer' ? Align(alignment: Alignment.centerLeft, child: SelectableText('${c['terms']}', style: FrText.body(size: 13, color: FrColors.ink))) : Column(children: [ContractDoc(id: c['id'], height: MediaQuery.of(context).size.height * .6), ContractPdfButton(id: c['id'])])],
                  ),
                ),
                if (c['status'] == 'offered') ...[
                  const SizedBox(height: 8),
                  if (c['phase'] == 'offer') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('This is an offer, not the contract. If you accept, our editors will send you the full contract to read and sign.', style: FrText.body(size: 12, color: FrColors.ink.withOpacity(.7)))),
                  Row(children: [
                    Expanded(child: PillButton(label: 'Decline', style: PillStyle.outline, onPressed: () async {
                      final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: Text(c['phase'] == 'offer' ? 'Decline this offer?' : 'Decline this contract?'), content: const Text('The editors will be told.'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Back')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Decline'))]));
                      if (ok != true) return;
                      final err = await a.run('contract', {'id': c['id'], 'accept': false});
                      if (context.mounted) toast(context, err ?? 'Declined');
                    })),
                    const SizedBox(width: 10),
                    Expanded(child: PillButton(label: c['phase'] == 'offer' ? 'Accept' : 'Read and sign', onPressed: () async {
                      if (c['phase'] == 'offer') {
                        final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Accept this offer?'), content: const Text('This is not the contract yet. Our editors will be told and will send you the full contract to read and sign.'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Back')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Accept'))]));
                        if (ok != true) return;
                        final err = await a.run('contract', {'id': c['id'], 'accept': true});
                        if (context.mounted) toast(context, err ?? 'Offer accepted. The full contract is coming.');
                        return;
                      }
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ContractSignScreen(c)));
                    })),
                  ]),
                ],
              ]),
            ),
        ];
      });
}

class PromotionsScreen extends StatelessWidget {
  const PromotionsScreen({super.key});
  @override
  Widget build(BuildContext context) => _Page('Promotions', (context) {
        final a = AuthorApi.I, books = AppState.I.mine;
        if (books.isEmpty) return [FrCard(child: EmptyState(Icons.rocket_launch_outlined, 'Nothing to promote yet', 'Once a story is live, the editors can feature it across Fictiva Read. You will see where it appears here.'))];
        return [
          for (final b in books)
            Builder(builder: (_) {
              final live = a.live.where((x) => x['id'] == b.id).toList();
              final slots = live.isEmpty ? <String>[] : [for (final s in (live.first['slots'] as List? ?? const [])) '$s'];
              return FrCard(
                margin: const EdgeInsets.only(bottom: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Cover.book(b, width: 52, shadow: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b.title, style: FrText.display(size: 17)),
                      const SizedBox(height: 8),
                      if (slots.isEmpty) Text('Not in a promotion slot yet. Keep writing and growing your readers.', style: FrText.body(size: 12.5)),
                      Wrap(spacing: 6, runSpacing: 6, children: [for (final s in slots) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.rocket_launch_rounded, size: 12, color: FrColors.ink), const SizedBox(width: 4), Text(slotLabels[s] ?? s, style: FrText.body(size: 11, color: FrColors.ink, weight: FontWeight.w700))]))]),
                    ]),
                  ),
                ]),
              );
            }),
        ];
      });
}

class ReaderReviewsScreen extends StatelessWidget {
  const ReaderReviewsScreen({super.key});
  @override
  Widget build(BuildContext context) => _Page('Reader Reviews', (context) {
        final r = AuthorApi.I.reviews;
        if (r.isEmpty) return [FrCard(child: EmptyState(Icons.reviews_outlined, 'No reviews yet', 'Reviews from your readers will show up here.'))];
        return [
          for (final x in r)
            FrCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text('${x['title']}', style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w800))), Stars(((x['rating'] ?? 0) as num).round(), size: 13)]),
                const SizedBox(height: 2),
                Text('${x['author']} · ${ago(DateTime.tryParse('${x['created_at']}') ?? DateTime.now())}', style: FrText.body(size: 11)),
                if ('${x['body']}'.isNotEmpty) ...[const SizedBox(height: 6), Text('${x['body']}', style: FrText.body(size: 13, color: FrColors.ink))],
                if (x['reply'] != null) Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(12)), child: Text('Your reply: ${x['reply']}', style: FrText.body(size: 12.5, color: FrColors.ink)))
                else Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => replyToReview(context, x), child: const Text('Reply'))),
              ]),
            ),
        ];
      });
}

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});
  @override
  Widget build(BuildContext context) => _Page('Author Announcements', (context) {
        final r = AuthorApi.I.announcements;
        if (r.isEmpty) return [FrCard(child: EmptyState(Icons.campaign_outlined, 'No announcements', 'News and updates from the editorial team appear here.'))];
        return [
          for (final x in r)
            FrCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${x['title']}', style: FrText.display(size: 18)),
                const SizedBox(height: 4),
                Text('${x['body']}', style: FrText.body(size: 13, color: FrColors.ink)),
                const SizedBox(height: 6),
                Text(ago(DateTime.tryParse('${x['created_at']}') ?? DateTime.now()), style: FrText.body(size: 11)),
              ]),
            ),
        ];
      });
}

class WritingStatsScreen extends StatelessWidget {
  const WritingStatsScreen({super.key});
  @override
  Widget build(BuildContext context) => _Page('Writing Statistics', (context) {
        final a = AuthorApi.I, books = AppState.I.mine;
        final words = a.live.fold<int>(0, (x, b) => x + (((b['chars'] ?? 0) as num) / 6).round());
        final chapters = a.live.fold<int>(0, (x, b) => x + ((b['chapters'] ?? 0) as num).toInt());
        final reads = books.fold<int>(0, (x, b) => x + b.reads);
        Widget big(String v, String l) => Expanded(child: FrCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v, style: FrText.display(size: 26)), Text(l, style: FrText.body(size: 12))])));
        return [
          Row(children: [big(compact(words), 'Words published'), const SizedBox(width: 10), big('$chapters', 'Chapters')]),
          const SizedBox(height: 10),
          Row(children: [big(compact(reads), 'Total views'), const SizedBox(width: 10), big('${books.length}', 'Live stories')]),
          const SizedBox(height: 18),
          Text('By story', style: FrText.display(size: 20)),
          const SizedBox(height: 8),
          for (final b in books) FrCard(margin: const EdgeInsets.only(bottom: 8), child: Row(children: [Expanded(child: Text(b.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700))), Text('${compact(b.reads)} reads · ${b.chapters} ch', style: FrText.body(size: 12))])),
        ];
      });
}


Future<void> replyToReview(BuildContext context, Map<String, dynamic> x) async {
  final t = TextEditingController();
  final send = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Reply to ${x['author']}', style: FrText.display(size: 22)),
        const SizedBox(height: 10),
        TextField(controller: t, maxLines: 4, maxLength: 600, decoration: const InputDecoration(hintText: 'Thank your reader or answer their question')),
        const SizedBox(height: 10),
        PillButton(label: 'Send reply', onPressed: () => Navigator.pop(ctx, true)),
      ]),
    ),
  );
  if (send != true || t.text.trim().isEmpty) return;
  final r = await AppState.I.api('review-reply', {'bookId': x['book_id'], 'rid': x['rid'], 'body': t.text.trim()});
  if (!context.mounted) return;
  toast(context, r == null ? (AppState.I.lastError ?? 'Could not send your reply.') : 'Reply sent');
  if (r != null) AuthorApi.I.refresh();
}
