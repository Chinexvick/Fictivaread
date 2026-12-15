import 'package:flutter/material.dart';
import '../../core/ads.dart';
import '../../core/guidelines_dialog.dart';
import '../../state/app_state.dart';
import '../../core/upgrade_nudge.dart';
import '../discover/discover_screen.dart';
import '../library/library_screen.dart';
import '../discover/short_screen.dart';
import '../discover/rank_screen.dart';
import '../profile/profile_screen.dart';
import '../../core/theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 1;

  @override
  void initState() {
    super.initState();
    // Readers who signed up before the guidelines existed agree to them once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !AppState.I.guest && AppState.I.onboarded && !AppState.I.guidelinesOk) showGuidelinesAgree(context, author: false);
    });
    // Once per session, a friendly nudge for readers still on the free plan.
    Future.delayed(Duration(seconds: AdsCfg.num_('nudge', 'afterSec', 50)), () { if (mounted) UpgradeNudge.show(context); });
  }
  static const _pages = [LibraryScreen(), DiscoverScreen(), ShortScreen(), RankScreen(), ProfileScreen()];
  static const _items = [
    (Icons.collections_bookmark_outlined, Icons.collections_bookmark_rounded, 'Library'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Discover'),
    (Icons.bolt_outlined, Icons.bolt_rounded, 'Short'),
    (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'Rank'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(22)), boxShadow: [BoxShadow(color: FrColors.plum.withValues(alpha: .10), blurRadius: 24, offset: const Offset(0, -6))]),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (var n = 0; n < _items.length; n++)
                Expanded(
                  child: InkResponse(
                    onTap: () => setState(() => _i = n),
                    radius: 40,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedScale(scale: _i == n ? 1.12 : 1, duration: const Duration(milliseconds: 200), curve: Curves.easeOutBack, child: Icon(_i == n ? _items[n].$2 : _items[n].$1, size: 25, color: _i == n ? FrColors.plum : const Color(0xFF9C8089))),
                      const SizedBox(height: 4),
                      Text(_items[n].$3, maxLines: 1, softWrap: false, style: FrText.body(size: 11.5, height: 1.1, color: _i == n ? FrColors.plum : const Color(0xFF9C8089), weight: _i == n ? FontWeight.w700 : FontWeight.w500)),
                      const SizedBox(height: 4),
                      AnimatedContainer(duration: const Duration(milliseconds: 200), width: _i == n ? 22 : 0, height: 3, decoration: BoxDecoration(color: FrColors.plum, borderRadius: BorderRadius.circular(3))),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
