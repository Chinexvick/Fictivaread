import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import 'author_api.dart';

const _blue = Color(0xFF2F6BFF), _red = Color(0xFFE5484D);

/// Step one: every book the writer has. Tapping a book opens that book's own calendar.
class AuthorCalendarScreen extends StatefulWidget {
  const AuthorCalendarScreen({super.key});
  @override
  State<AuthorCalendarScreen> createState() => _BooksState();
}

class _BooksState extends State<AuthorCalendarScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AuthorApi.I.post('writing');
    if (!mounted) return;
    setState(() {
      _d = r;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final books = [for (final b in (_d?['books'] as List? ?? const [])) b as Map<String, dynamic>];
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
                  Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Writing calendar', style: FrText.display(size: 28)))]),
                  const SizedBox(height: 6),
                  Text('Choose a book to see the days you wrote it.', style: FrText.body(size: 13)),
                  const SizedBox(height: 14),
                  if (books.isEmpty) FrCard(child: EmptyState(Icons.calendar_month_rounded, 'No books yet', 'Start a story and your writing days will show up here.')),
                  for (final b in books)
                    FrCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookCalendarScreen(book: b, today: '${_d?['today']}'))),
                      child: Row(children: [
                        Container(width: 44, height: 44, decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.menu_book_rounded, color: FrColors.plum)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${b['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('${_fmt((b['total'] as num).toInt())} words written in total', style: FrText.body(size: 12.5)),
                        ])),
                        const Icon(Icons.chevron_right_rounded),
                      ]),
                    ),
                ]),
              ),
      ),
    );
  }
}

String _fmt(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

/// Step two: one book. Blue = wrote that day, red = did not, with words for the day, week, month and year.
class BookCalendarScreen extends StatefulWidget {
  const BookCalendarScreen({super.key, required this.book, required this.today});
  final Map<String, dynamic> book;
  final String today;
  @override
  State<BookCalendarScreen> createState() => _CalState();
}

class _CalState extends State<BookCalendarScreen> {
  late final Map<String, int> _days;
  late final DateTime _today, _start;
  late DateTime _month;
  late DateTime _sel;

  static String _k(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static DateTime _d0(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _days = {for (final e in ((widget.book['days'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toInt()};
    final t = DateTime.tryParse(widget.today) ?? DateTime.now();
    _today = _d0(t);
    final s = DateTime.tryParse('${widget.book['start']}');
    _start = s == null ? _today : _d0(s);
    _month = DateTime(_today.year, _today.month, 1);
    _sel = _today;
  }

  int _sum(DateTime from, DateTime to) {
    var n = 0;
    for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
      n += _days[_k(d)] ?? 0;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final first = DateTime(_month.year, _month.month, 1);
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday % 7;
    const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    var wrote = 0, missed = 0;
    final cells = <Widget>[for (var i = 0; i < lead; i++) const SizedBox()];
    for (var d = 1; d <= count; d++) {
      final day = DateTime(_month.year, _month.month, d);
      final did = (_days[_k(day)] ?? 0) > 0;
      final inRange = !day.isBefore(_start) && !day.isAfter(_today);
      final isToday = day == _today;
      Color? bg;
      if (inRange && did) {
        bg = _blue;
        wrote++;
      } else if (inRange && !isToday) {
        bg = _red;
        missed++;
      }
      final sel = day == _sel;
      cells.add(GestureDetector(
        onTap: () => setState(() => _sel = day),
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: sel ? Border.all(color: FrColors.ink, width: 2) : (isToday ? Border.all(color: FrColors.plum, width: 1.5) : null)),
            child: Text('$d', style: FrText.body(size: 13, color: bg != null ? Colors.white : (day.isAfter(_today) ? FrColors.line : FrColors.ink), weight: FontWeight.w700)),
          ),
        ),
      ));
    }
    final wkStart = _sel.subtract(Duration(days: _sel.weekday % 7));
    final wkEnd = wkStart.add(const Duration(days: 6));
    final dayW = _days[_k(_sel)] ?? 0;
    final weekW = _sum(wkStart, wkEnd.isAfter(_today) ? _today : wkEnd);
    final monthW = _sum(DateTime(_sel.year, _sel.month, 1), DateTime(_sel.year, _sel.month + 1, 0));
    final yearW = _sum(DateTime(_sel.year, 1, 1), DateTime(_sel.year, 12, 31));
    Widget stat(String l, int n, {bool big = false}) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(color: big ? FrColors.plum : FrColors.chip, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Text(_fmt(n), style: FrText.display(size: 20, color: big ? Colors.white : FrColors.ink)),
              const SizedBox(height: 2),
              Text(l, style: FrText.body(size: 11.5, color: big ? Colors.white70 : FrColors.ink)),
            ]),
          ),
        );
    final selLabel = _sel == _today ? 'Today' : '${names[_sel.month - 1].substring(0, 3)} ${_sel.day}, ${_sel.year}';
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('${widget.book['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 24)))]),
          const SizedBox(height: 14),
          FrCard(
            child: Column(children: [
              Row(children: [
                IconCircle(Icons.chevron_left_rounded, onTap: () => setState(() => _month = DateTime(_month.year, _month.month - 1, 1))),
                Expanded(child: Center(child: Text('${names[_month.month - 1]} ${_month.year}', style: FrText.display(size: 20)))),
                IconCircle(Icons.chevron_right_rounded, onTap: () => setState(() => _month = DateTime(_month.year, _month.month + 1, 1))),
              ]),
              const SizedBox(height: 10),
              Row(children: [for (final w in const ['S', 'M', 'T', 'W', 'T', 'F', 'S']) Expanded(child: Center(child: Text(w, style: FrText.body(size: 12, weight: FontWeight.w700))))]),
              const SizedBox(height: 6),
              GridView.count(crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.05, children: cells),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 12, height: 12, decoration: const BoxDecoration(color: _blue, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('Wrote ($wrote)', style: FrText.body(size: 12.5)),
                const SizedBox(width: 18),
                Container(width: 12, height: 12, decoration: const BoxDecoration(color: _red, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('Did not write ($missed)', style: FrText.body(size: 12.5)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Text('Words written · $selLabel', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(children: [stat(_sel == _today ? 'Today' : 'That day', dayW, big: true), stat('This week', weekW), stat('This month', monthW), stat('This year', yearW)]),
          const SizedBox(height: 10),
          Text('Words are counted on the day you add a chapter to this book. Tap any day to see its numbers.', style: FrText.body(size: 12)),
        ]),
      ),
    );
  }
}
