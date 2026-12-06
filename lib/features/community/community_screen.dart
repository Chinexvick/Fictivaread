import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../core/images.dart';
import '../../core/widgets/common.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});
  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  bool _followingOnly = false;
  final _s = AppState.I;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final list = _s.posts.where((p) => !_followingOnly || _s.following.contains(p.author) || p.mine).toList();
        return Scaffold(
          floatingActionButton: Padding(padding: const EdgeInsets.only(bottom: 8), child: FloatingActionButton.extended(
            elevation: 2,
            shape: const StadiumBorder(),
            backgroundColor: FrColors.ink,
            foregroundColor: Colors.white,
            onPressed: () {
              if (gate(context)) _compose();
            },
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Post'),
          )),
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(color: FrColors.ink, onRefresh: _s.refresh, child: ListView(padding: const EdgeInsets.only(bottom: 170), children: [
              Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: Row(children: [if (Navigator.of(context).canPop()) IconButton(padding: EdgeInsets.zero, alignment: Alignment.centerLeft, icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)), Text('Community', style: FrText.display(size: 28))])),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Row(children: [FrChip('All', selected: !_followingOnly, onTap: () => setState(() => _followingOnly = false)), const SizedBox(width: 8), FrChip('Following', selected: _followingOnly, onTap: () => setState(() => _followingOnly = true))]),
              ),
              if (list.isEmpty) EmptyState(Icons.forum_outlined, _followingOnly ? 'Nothing from your authors yet' : 'Start the conversation', _followingOnly ? 'Follow authors to see their updates here.' : 'Share an update, ask a question or run a poll.'),
              for (final p in list) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: _PostTile(p)),
            ])),
          ),
        );
      },
    );
  }

  void _compose() {
    final c = TextEditingController();
    final opts = <TextEditingController>[];
    var cover = false;
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('New post', style: FrText.display(size: 24)),
            const SizedBox(height: 10),
            TextField(controller: c, maxLines: 4, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Share an update, ask a question, start a discussion...', counterText: '')),
            for (final o in opts) Padding(padding: const EdgeInsets.only(top: 8), child: TextField(controller: o, maxLength: 80, decoration: const InputDecoration(hintText: 'Poll option', isDense: true, counterText: ''))),
            Row(children: [
              TextButton.icon(onPressed: opts.length < 4 ? () => set(() => opts.add(TextEditingController())) : null, icon: const Icon(Icons.poll_outlined), label: const Text('Add poll option')),
              TextButton.icon(onPressed: () => set(() => cover = !cover), icon: Icon(cover ? Icons.image : Icons.image_outlined), label: Text(cover ? 'Cover added' : 'Add cover')),
            ]),
            Text('Be kind. No spam, hate or spoilers without a warning.', style: FrText.body(size: 11.5)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: () {
                  if (c.text.trim().isEmpty) return;
                  final os = opts.map((e) => e.text.trim()).where((e) => e.isNotEmpty).toList();
                  _s.addPost(c.text.trim(), poll: os.length >= 2 ? Poll(os) : null, cover: cover);
                  Navigator.pop(ctx);
                },
                child: const Text('Publish'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile(this.p);
  final Post p;
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final isMe = p.mine;
    return FrCard(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (p.pinned) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [const Icon(Icons.push_pin_rounded, size: 14, color: FrColors.plum), Text(' Pinned', style: FrText.body(size: 11.5, color: FrColors.plum, weight: FontWeight.w800))])),
        Row(children: [
          GestureDetector(onTap: () => openAuthor(context, p.author), child: Avatar(p.author, size: 44)),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => openAuthor(context, p.author),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w800)), Text(ago(p.at), style: FrText.body(size: 11.5))]),
            ),
          ),
          if (!isMe && !s.following.contains(p.author)) FollowPill(p.author),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded, color: FrColors.muted),
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            onSelected: (v) {
              if (v == 'pin') s.pin(p);
              if (v == 'delete') {
                s.deletePost(p);
                toast(context, 'Post deleted');
              }
              if (v == 'unfollow') s.toggleFollow(p.author);
              if (v == 'report' && gate(context)) {
                s.report(p, 'Reported from the app');
                toast(context, 'Thanks. We will review this post.');
              }
            },
            itemBuilder: (_) => [
              if (isMe) PopupMenuItem(value: 'pin', child: Text(p.pinned ? 'Unpin' : 'Pin to top')),
              if (isMe) const PopupMenuItem(value: 'delete', child: Text('Delete post')),
              if (!isMe && s.following.contains(p.author)) const PopupMenuItem(value: 'unfollow', child: Text('Unfollow')),
              if (!isMe) const PopupMenuItem(value: 'report', child: Text('Report post')),
            ],
          ),
        ]),
        const SizedBox(height: 10),
        Text(p.body, style: FrText.body(size: 14.5, color: FrColors.ink, height: 1.5)),
        if (p.cover != null) ...[
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(22), child: Stack(children: [Image.asset('assets/img/cover_b1.jpg', height: 190, width: double.infinity, fit: BoxFit.cover, cacheWidth: 800), Container(height: 190, color: Colors.black38, alignment: Alignment.center, child: Text('NEW UPDATE', style: FrText.display(size: 24, color: Colors.white)))])),
        ],
        if (p.poll != null) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < p.poll!.options.length; i++) _PollOption(p, i),
        ],
        const SizedBox(height: 10),
        Row(children: [
          InkWell(onTap: () {
            if (gate(context)) s.like(p);
          }, child: Row(children: [Icon(p.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 20, color: p.liked ? Colors.pink : FrColors.muted), const SizedBox(width: 5), Text('${p.likes}', style: FrText.body(size: 12.5))])),
          const SizedBox(width: 22),
          InkWell(onTap: () => _comments(context), child: Row(children: [const Icon(Icons.chat_bubble_outline_rounded, size: 19, color: FrColors.muted), const SizedBox(width: 5), Text('${p.comments.length}', style: FrText.body(size: 12.5))])),
        ]),
      ]),
    );
  }

  void _comments(BuildContext context) {
    final c = TextEditingController();
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Comments', style: FrText.display(size: 24)),
            const SizedBox(height: 8),
            if (p.comments.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Be the first to comment.', style: FrText.body())),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .42),
              child: ListView(shrinkWrap: true, children: [
                for (final t in p.comments)
                  Builder(builder: (_) {
                    final k = t.indexOf(': ');
                    final who = k > 0 && k < 42 ? t.substring(0, k) : 'Reader';
                    final what = k > 0 && k < 42 ? t.substring(k + 2) : t;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Avatar(who, size: 34),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: FrColors.line)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(who, style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800)), const SizedBox(height: 2), Text(what, style: FrText.body(size: 13.5, color: FrColors.ink))]),
                          ),
                        ),
                      ]),
                    );
                  }),
              ]),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Add a comment',
                counterText: '',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send_rounded, color: FrColors.ink),
                  onPressed: () {
                    if (c.text.trim().isEmpty || !gate(ctx)) return;
                    AppState.I.comment(p, c.text.trim());
                    c.clear();
                    set(() {});
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption(this.p, this.i);
  final Post p;
  final int i;
  @override
  Widget build(BuildContext context) {
    final poll = p.poll!;
    final voted = poll.mine != null;
    final pct = poll.total == 0 ? 0.0 : poll.votes[i] / poll.total;
    return GestureDetector(
      onTap: () {
        if (gate(context)) AppState.I.vote(p, i);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        height: 44,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: poll.mine == i ? FrColors.ink : FrColors.line)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(children: [
            if (voted) FractionallySizedBox(widthFactor: pct, child: Container(color: FrColors.chip)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(children: [Expanded(child: Text(poll.options[i], style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w700))), if (voted) Text('${(pct * 100).round()}%', style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800))])),
          ]),
        ),
      ),
    );
  }
}
