import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover.dart';
import '../../core/widgets/pill_button.dart';
import '../../state/app_state.dart';

/// Daily check-in: tap once a day for coins, keep the flame alive.
class StreakCard extends StatefulWidget {
  const StreakCard({super.key});
  @override
  State<StreakCard> createState() => _StreakCardState();
}

class _StreakCardState extends State<StreakCard> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final done = s.checkedIn;
    final day = done ? s.streak : s.streak + 1;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: FrColors.ink, borderRadius: BorderRadius.circular(28)),
      child: Column(children: [
        Row(children: [
          Container(width: 50, height: 50, decoration: BoxDecoration(color: done ? const Color(0xFFF2C46A) : Colors.white12, shape: BoxShape.circle), child: Icon(Icons.local_fire_department_rounded, color: done ? FrColors.ink : const Color(0xFFF2C46A), size: 27))
              .animate(key: ValueKey(done), onPlay: (c) => done ? null : c.repeat(reverse: true))
              .scale(begin: const Offset(1, 1), end: const Offset(1.08, 1.08), duration: 900.ms),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(done ? '${s.streak}-day streak' : (s.streak == 0 ? 'Start your streak' : 'Keep your ${s.streak}-day streak'), style: FrText.display(size: 20, color: Colors.white)),
              Text(done ? 'Come back tomorrow for more ZUBA.' : 'Check in today and earn free ZUBA.', style: FrText.body(size: 12.5, color: Colors.white60)),
            ]),
          ),
          GestureDetector(
            onTap: done || _busy
                ? null
                : () async {
                    if (!gate(context)) return;
                    setState(() => _busy = true);
                    final r = await s.checkIn();
                    if (!context.mounted) return;
                    setState(() => _busy = false);
                    toast(context, r == null ? (s.lastError ?? 'Could not check in. Try again.') : '+$r ZUBA. Day ${s.streak} done!');
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(color: done ? Colors.white12 : Colors.white, borderRadius: BorderRadius.circular(30)),
              child: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Text(done ? 'Done' : 'Check in', style: FrText.body(size: 13, color: done ? Colors.white70 : FrColors.ink, weight: FontWeight.w800)),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          for (var d = 1; d <= 7; d++)
            Expanded(
              child: Column(children: [
                Container(
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: d <= ((s.streak - 1) % 7) + (s.streak == 0 ? 0 : 1) ? const Color(0xFFF2C46A) : Colors.white10, borderRadius: BorderRadius.circular(10), border: !done && d == ((day - 1) % 7) + 1 ? Border.all(color: Colors.white54) : null),
                  child: d == 7 ? Icon(Icons.card_giftcard_rounded, size: 15, color: d <= ((s.streak - 1) % 7) + (s.streak == 0 ? 0 : 1) ? FrColors.ink : Colors.white54) : Text('+${min(2 + d, 10)}', style: FrText.body(size: 11, color: d <= ((s.streak - 1) % 7) + (s.streak == 0 ? 0 : 1) ? FrColors.ink : Colors.white54, weight: FontWeight.w800)),
                ),
                const SizedBox(height: 4),
                Text('D$d', style: FrText.body(size: 10, color: Colors.white38, weight: FontWeight.w700)),
              ]),
            ),
        ]),
      ]),
    );
  }
}

/// "Surprise me": shuffles the shelf and deals one story.
class SurpriseCard extends StatelessWidget {
  const SurpriseCard({super.key});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => _deal(context),
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 26, 20, 0),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FrColors.lavender, Color(0xFFFFD6EE)])),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Can\'t decide?', style: FrText.display(size: 24)),
                const SizedBox(height: 4),
                Text('Let us deal you a story you have not opened yet.', style: FrText.body(size: 13, color: FrColors.ink)),
                const SizedBox(height: 14),
                Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11), decoration: BoxDecoration(color: FrColors.ink, borderRadius: BorderRadius.circular(30)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.casino_rounded, color: Colors.white, size: 17), const SizedBox(width: 7), Text('Surprise me', style: FrText.body(size: 13, color: Colors.white, weight: FontWeight.w800))])),
              ]),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.auto_awesome_rounded, size: 54, color: FrColors.plum).animate(onPlay: (c) => c.repeat(reverse: true)).rotate(begin: -.03, end: .03, duration: 1400.ms),
          ]),
        ),
      );

  static void _deal(BuildContext context) {
    final s = AppState.I;
    var pool = s.books.where((b) => !s.progress.containsKey(b.id) && b.authorId != 'me').toList();
    if (pool.isEmpty) pool = s.books.toList();
    if (pool.isEmpty) return;
    final rnd = Random();
    var b = pool[rnd.nextInt(pool.length)];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Tonight you are reading', style: FrText.body(size: 13, color: FrColors.plum, weight: FontWeight.w800)),
            const SizedBox(height: 16),
            Cover.book(b, width: 150).animate(key: ValueKey(b.id)).flipH(begin: .5, end: 0, duration: 450.ms, curve: Curves.easeOutBack).fadeIn(duration: 200.ms),
            const SizedBox(height: 18),
            Text(b.title, textAlign: TextAlign.center, style: FrText.display(size: 26)),
            const SizedBox(height: 6),
            Text(b.blurb, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: FrText.body(size: 13.5)),
            const SizedBox(height: 18),
            PillButton(
              label: 'Open story',
              onPressed: () {
                Navigator.pop(ctx);
                openBook(context, b);
              },
            ),
            TextButton.icon(onPressed: () => set(() => b = pool[rnd.nextInt(pool.length)]), icon: const Icon(Icons.casino_rounded, size: 18), label: const Text('Deal again')),
          ]),
        ),
      ),
    );
  }
}
