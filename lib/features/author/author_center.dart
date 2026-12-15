import 'package:flutter/material.dart';
import 'manuscript_import.dart';
import '../../core/pick.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models.dart';
import '../../data/seed.dart';
import '../../state/app_state.dart';
import '../discover/book_detail.dart';
import 'author_api.dart';

String monoName(Monetisation m) => switch (m) { Monetisation.free => 'Free', Monetisation.coins => 'Coins', Monetisation.tier => 'Monthly tier' };

Widget authLabel(String t) => Padding(padding: const EdgeInsets.only(bottom: 8, top: 18), child: Text(t, style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)));

class CoverPicker extends StatelessWidget {
  const CoverPicker({required this.title, required this.author, required this.cover, required this.onPicked});
  final String title, author;
  final String? cover;
  final ValueChanged<String> onPicked;
  @override
  Widget build(BuildContext context) => Row(children: [
        Cover(image: cover == null ? null : NetworkImage(AppState.assetUrl(cover!)), asset: 'assets/img/cover_x1.jpg', title: title.isEmpty ? 'Your title' : title, author: author, width: 96, bare: cover != null),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Cover', style: FrText.display(size: 20)),
            const SizedBox(height: 4),
            Text('Upload your finished cover design. A tall image works best.', style: FrText.body(size: 12.5)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () async {
                final id = await pickAndUpload(context);
                if (id != null) onPicked(id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: FrColors.line)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.image_outlined, size: 17), const SizedBox(width: 6), Text(cover == null ? 'Upload photo' : 'Change photo', style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800))]),
              ),
            ),
          ]),
        ),
      ]);
}

class ChapterEditor extends StatefulWidget {
  const ChapterEditor({super.key, required this.book, this.n});
  final Book book;
  final int? n; // null = new chapter
  @override
  State<ChapterEditor> createState() => _ChapterEditorState();
}

class _ChapterEditorState extends State<ChapterEditor> {
  final _t = TextEditingController(), _b = TextEditingController();
  bool _busy = false, _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.n != null) {
      _loading = true;
      AppState.I.chapter(widget.book, widget.n!).then((v) {
        if (!mounted) return;
        _t.text = v.$1;
        _b.text = v.$2;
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
    final err = await AppState.I.saveChapter(widget.book, n: widget.n, title: _t.text.trim(), body: _b.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return toast(context, err);
    Navigator.pop(context);
    toast(context, widget.n == null ? 'Chapter ${widget.book.chapters} published' : 'Chapter updated');
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.n ?? widget.book.chapters + 1;
    final words = _b.text.trim().isEmpty ? 0 : _b.text.trim().split(RegExp(r'\s+')).length;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              IconCircle(Icons.close_rounded, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Chapter $n', style: FrText.display(size: 24)), Text('$words / 2,000 words · keep it between 500 and 2,000', style: FrText.body(size: 12, color: words >= minWords && words <= maxWords ? const Color(0xFF1E8E4F) : FrColors.orchid))])),
              SizedBox(width: 120, child: PillButton(label: widget.n == null ? 'Publish' : 'Save', loading: _busy, onPressed: _loading ? null : _save)),
            ]),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4))
                : ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
                    TextField(controller: _t, maxLength: 120, textCapitalization: TextCapitalization.words, style: FrText.cover(size: 26, color: FrColors.ink), decoration: InputDecoration(hintText: 'Chapter title', hintStyle: FrText.cover(size: 26, color: const Color(0xFFBFB5C5)), counterText: '', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.zero)),
                    const Divider(color: FrColors.line, height: 24),
                    TextField(controller: _b, maxLines: null, minLines: 14, textCapitalization: TextCapitalization.sentences, style: FrText.body(size: 16, color: FrColors.ink, height: 1.7), decoration: const InputDecoration(hintText: 'Write your chapter...', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.zero)),
                  ]),
          ),
        ]),
      ),
    );
  }
}

class ManageStory extends StatelessWidget {
  const ManageStory({super.key, required this.book});
  final Book book;

  void _edit(BuildContext context) {
    final t = TextEditingController(text: book.title), bl = TextEditingController(text: book.blurb);
    var g = book.genre;
    var busy = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.of(ctx).viewInsets.bottom + 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Story details', style: FrText.display(size: 24)),
            authLabel('Title'),
            TextField(controller: t, maxLength: 120, decoration: const InputDecoration(counterText: '')),
            authLabel('Genre'),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final x in genres.skip(1)) FrChip(x, selected: g == x, onTap: () => set(() => g = x))]),
            authLabel('Blurb'),
            TextField(controller: bl, maxLines: 4, maxLength: 2000, decoration: const InputDecoration(counterText: '')),
            const SizedBox(height: 18),
            PillButton(
              label: 'Save',
              loading: busy,
              onPressed: () async {
                set(() => busy = true);
                final err = await AppState.I.editBook(book, title: t.text.trim(), blurb: bl.text.trim(), genre: g);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                toast(context, err ?? 'Story updated');
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final pending = s.requests.where((r) => r.book.id == book.id).toList();
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
              Row(children: [
                IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 14),
                Expanded(child: Text('Manage story', style: FrText.display(size: 28))),
                IconCircle(Icons.visibility_outlined, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookDetail(book: book)))),
              ]),
              const SizedBox(height: 20),
              CoverPicker(
                title: book.title,
                author: book.author,
                cover: book.cover,
                onPicked: (id) async {
                  final err = await s.editBook(book, cover: id);
                  if (context.mounted) toast(context, err ?? 'Cover updated');
                },
              ),
              const SizedBox(height: 20),
              FrCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text(book.title, style: FrText.display(size: 21))), GestureDetector(onTap: () => _edit(context), child: Text('Edit', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)))]),
                  const SizedBox(height: 4),
                  Text('${book.genre} · ${compact(book.reads)} views · ${book.rating == 0 ? 'No ratings yet' : '${book.rating.toStringAsFixed(1)} rating'}', style: FrText.body(size: 12.5)),
                  const SizedBox(height: 8),
                  Text(book.blurb, maxLines: 3, overflow: TextOverflow.ellipsis, style: FrText.body(size: 13.5, color: FrColors.ink)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Text('Status', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
                    const Spacer(),
                    for (final st in const ['Ongoing', 'Completed'])
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FrChip(st, selected: book.status == st, onTap: () async {
                          if (book.status == st) return;
                          if (book.status == 'Completed') return toast(context, 'A completed story cannot go back to ongoing.');
                          final sure = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Mark as completed?'), content: const Text('This is final. A completed story cannot be set back to ongoing and no more chapters can be added.'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Mark completed'))]));
                          if (sure != true) return;
                          final err = await s.editBook(book, status: st);
                          if (err != null && context.mounted) toast(context, err);
                        }),
                      ),
                  ]),
                ]),
              ),
              const SizedBox(height: 26),
              Row(children: [Expanded(child: Text('Chapters', style: FrText.display(size: 24))), Text('${book.chapters}', style: FrText.display(size: 24, color: const Color(0xFFBFB5C5)))]),
              const SizedBox(height: 10),
              if (book.status == 'Completed')
                Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(18)), child: Row(children: [const Icon(Icons.lock_rounded, size: 18), const SizedBox(width: 10), Expanded(child: Text('This story is complete, so it is locked. Chapters cannot be added or reopened.', style: FrText.body(size: 13, color: FrColors.ink)))]))
              else ...[
                PillButton(label: 'Write chapter ${book.chapters + 1}', icon: Icons.edit_rounded, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChapterEditor(book: book)))),
                const SizedBox(height: 8),
                PillButton(label: 'Upload next chapters (.docx or .txt)', icon: Icons.upload_file_rounded, onPressed: () => continueUpload(context, book)),
              ],
              const SizedBox(height: 10),
              FrCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  for (var n = book.chapters; n >= 1; n--)
                    ListTile(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChapterEditor(book: book, n: n))),
                      leading: Text(n.toString().padLeft(2, '0'), style: FrText.display(size: 19, color: const Color(0xFFBFB5C5))),
                      title: Text(book.chapterTitles[n] ?? 'Chapter $n', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 14.5, color: FrColors.ink, weight: FontWeight.w700)),
                      subtitle: Text(book.mono == Monetisation.free || n <= book.freeChapters ? 'Free' : (book.mono == Monetisation.coins ? '${book.coinPrice} ZUBA' : 'Tier'), style: FrText.body(size: 11.5)),
                      trailing: const Icon(Icons.edit_outlined, size: 18, color: FrColors.muted),
                    ),
                ]),
              ),
              const SizedBox(height: 26),
              Text('Monetisation', style: FrText.display(size: 24)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(22)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.shield_outlined, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Currently ${monoName(book.mono)}. This story is live, so access rules are protected. Your request goes to the Head Admin, who approves or declines it. If approved, the change starts after a 14-day notice, and readers who already unlocked chapters or subscribed keep their access.', style: FrText.body(size: 12.5, color: FrColors.ink))),
                ]),
              ),
              const SizedBox(height: 10),
              for (final r in pending)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FrCard(child: Row(children: [const Icon(Icons.schedule_rounded), const SizedBox(width: 12), Expanded(child: Text('Switching to ${monoName(r.to)} on ${r.effective.day}/${r.effective.month}/${r.effective.year}', style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w700)))])),
                ),
              if (pending.isEmpty)
                for (final m in Monetisation.values.where((m) => m != book.mono))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FrCard(
                      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                      child: Row(children: [
                        Expanded(child: Text('Switch to ${monoName(m)}', style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700))),
                        TextButton(
                          onPressed: () async {
                            final yes = await showDialog<bool>(
                              context: context,
                              builder: (d) => AlertDialog(
                                title: Text('Switch to ${monoName(m)}?'),
                                content: const Text('Your request is sent to the Head Admin for approval. If approved, readers are told and the change starts 14 days later. Anything they already unlocked stays theirs.'),
                                actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Request change'))],
                              ),
                            );
                            if (yes != true) return;
                            final err = await s.requestMonoChange(book, m);
                            if (context.mounted) toast(context, err ?? 'Request sent to the Head Admin');
                          },
                          child: const Text('Request'),
                        ),
                      ]),
                    ),
                  ),
            ]),
          ),
        );
      },
    );
  }
}


/// Continue a live story: upload the next chapters from a file. Chapters are numbered after the last one automatically.
Future<void> continueUpload(BuildContext context, Book book) async {
  List<Map<String, String>>? ch;
  try {
    ch = await ManuscriptImport.pick();
  } catch (e) {
    if (context.mounted) toast(context, '$e');
    return;
  }
  if (ch == null || !context.mounted) return;
  final bad = [for (var i = 0; i < ch.length; i++) if (ManuscriptImport.words(ch[i]['body']!) < ManuscriptImport.minWords || ManuscriptImport.words(ch[i]['body']!) > ManuscriptImport.maxWords) i + 1];
  if (bad.isNotEmpty) return toast(context, 'Each chapter needs ${ManuscriptImport.minWords} to ${ManuscriptImport.maxWords} words. Check part ${bad.take(5).join(', ')}.');
  final yes = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: Text('Add ${ch!.length} chapter${ch.length == 1 ? '' : 's'}?'), content: Text('They will follow chapter ${book.chapters} as chapter ${book.chapters + 1}${ch.length > 1 ? ' to ${book.chapters + ch.length}' : ''}.'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Add'))]));
  if (yes != true) return;
  final r = await AppState.I.api('append-chapters', {'bookId': book.id, 'chapters': ch, 'expect': book.chapters});
  if (!context.mounted) return;
  if (r == null) return toast(context, AppState.I.lastError ?? 'Could not add chapters.');
  await AppState.I.refresh();
  if (context.mounted) toast(context, 'Chapters added');
}
