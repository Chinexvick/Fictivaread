import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../features/profile/extras.dart';
import '../state/app_state.dart';
import 'ads.dart';
import 'theme.dart';

/// "Go ad-free" pop-up: a playful bottom sheet where little ads get swept away.
class UpgradeNudge {
  UpgradeNudge._();
  static bool _open = false;
  static int _turns = 0;

  /// Called on every chapter turn; shows the sheet every few chapters for readers on the free plan.
  static void onChapterTurn(BuildContext context) {
    if (AppState.I.vip || !AdsCfg.enabled || !AdsCfg.flag('nudge', 'enabled')) return;
    _turns++;
    if (_turns % AdsCfg.num_('nudge', 'everyChapters', 4).clamp(1, 100) == 0) show(context);
  }

  static Future<void> show(BuildContext context) async {
    if (_open || AppState.I.vip || !AdsCfg.enabled || !AdsCfg.flag('nudge', 'enabled')) return;
    _open = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NudgeSheet(),
    );
    _open = false;
  }
}

class _NudgeSheet extends StatefulWidget {
  const _NudgeSheet();
  @override
  State<_NudgeSheet> createState() => _NudgeSheetState();
}

class _NudgeSheetState extends State<_NudgeSheet> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  int _wait = AdsCfg.num_('nudge', 'wait', 4);

  @override
  void initState() {
    super.initState();
    _tick();
  }

  void _tick() async {
    while (_wait > 0) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() => _wait--);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 14, 24, 18 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF45081E), Color(0xFF7A1238)]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 44, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 14),
        SizedBox(
          height: 150,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = _c.value;
              return Stack(alignment: Alignment.center, children: [
                // little "AD" chips get blown away from the crown
                for (var i = 0; i < 6; i++) _chip(i, t),
                Transform.scale(
                  scale: 1 + .06 * math.sin(t * 2 * math.pi),
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFFF2C46A), Color(0xFFD9962B)]), boxShadow: [BoxShadow(color: const Color(0xFFF2C46A).withValues(alpha: .45), blurRadius: 26)]),
                    child: const Icon(Icons.workspace_premium_rounded, size: 46, color: Color(0xFF45081E)),
                  ),
                ),
              ]);
            },
          ),
        ),
        Text(AdsCfg.str('nudge', 'title'), style: FrText.display(size: 27, color: Colors.white)),
        const SizedBox(height: 6),
        Text(AdsCfg.str('nudge', 'body'), textAlign: TextAlign.center, style: FrText.body(size: 13.5, color: Colors.white70)),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFF2C46A), foregroundColor: const Color(0xFF45081E), padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
            icon: const Icon(Icons.block_rounded, size: 20),
            label: Text(AdsCfg.str('nudge', 'button'), style: FrText.body(size: 15.5, color: const Color(0xFF45081E), weight: FontWeight.w800)),
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipScreen()));
            },
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _wait > 0 ? null : () => Navigator.pop(context),
          child: Text(_wait > 0 ? 'Keep the ads (${_wait}s)' : 'Keep the ads for now', style: FrText.body(size: 12.5, color: Colors.white.withValues(alpha: _wait > 0 ? .35 : .7), weight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _chip(int i, double t) {
    final p = ((t + i / 6) % 1.0);
    final angle = i * math.pi / 3 + .4;
    final r = 28 + p * 120;
    return Positioned(
      left: null,
      child: Transform.translate(
        offset: Offset(math.cos(angle) * r, math.sin(angle) * r * .7),
        child: Opacity(
          opacity: (1 - p).clamp(0, 1),
          child: Transform.rotate(
            angle: p * 2.4 * (i.isEven ? 1 : -1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
              child: Text('AD', style: FrText.body(size: 10, color: FrColors.plum, weight: FontWeight.w900)),
            ),
          ),
        ),
      ),
    );
  }
}
