import 'package:flutter/material.dart';
import '../../core/pay_flow.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../state/app_state.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    if (s.cfg.isEmpty) s.loadConfig();
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final packs = [for (final p in (s.cfg['packs'] as List? ?? const [])) ((p['coins'] as num).toInt(), (p['bonus'] as num).toInt(), (p['ngn'] as num).toInt(), '${p['tag'] ?? ''}')];
        return Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text('Wallet', style: FrText.display(size: 28))]),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(color: FrColors.ink, borderRadius: BorderRadius.circular(32)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Your balance', style: FrText.body(size: 13, color: Colors.white60)),
                    const SizedBox(height: 4),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${s.coins}', style: FrText.display(size: 52, color: Colors.white)), Padding(padding: const EdgeInsets.only(left: 8, bottom: 9), child: Text('coins', style: FrText.body(size: 15, color: Colors.white70)))]),
                    const SizedBox(height: 6),
                    Text('Plus ${s.bonus} bonus ZUBA, spent first. Unlocked chapters stay yours.', style: FrText.body(size: 12, color: Colors.white60)),
                  ]),
                ),
                Container(width: 58, height: 58, decoration: const BoxDecoration(color: Color(0xFFF2C46A), shape: BoxShape.circle), child: const ZubaIcon(color: FrColors.ink, size: 28)),
              ]),
            ),
            const SizedBox(height: 24),
            Text('Top up', style: FrText.display(size: 24)),
            const SizedBox(height: 12),
            for (var i = 0; i < packs.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: () {
                    if (!gate(context)) return;
                    payFlow(context, {'kind': 'coins', 'pack': i}).then((ok) {
                      if (ok && context.mounted) toast(context, '${packs[i].$1}${packs[i].$2 > 0 ? ' + ${packs[i].$2} bonus' : ''} ZUBA added');
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: i == 0 ? FrColors.orchid : FrColors.line, width: i == 0 ? 1.6 : 1)),
                    clipBehavior: Clip.antiAlias,
                    child: Row(children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${packs[i].$1}', style: FrText.display(size: 26)), const SizedBox(width: 5), Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('Coins', style: FrText.body(size: 13)))]),
                            if (packs[i].$2 > 0) Container(margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: FrColors.blush, borderRadius: BorderRadius.circular(20)), child: Text('+${packs[i].$2} Bonus', style: FrText.body(size: 11, color: FrColors.orchid, weight: FontWeight.w800))),
                          ]),
                        ),
                      ),
                      Container(
                        width: 130,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        color: i == 0 ? FrColors.blush : FrColors.paper,
                        child: Column(children: [Text('₦${packs[i].$3.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',')}', style: FrText.body(size: 16, color: FrColors.ink, weight: FontWeight.w800)), if (packs[i].$4.isNotEmpty) Text(packs[i].$4, style: FrText.body(size: 12, color: FrColors.orchid, weight: FontWeight.w800))]),
                      ),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Text('Pay securely online. ZUBA is added to your balance as soon as your payment is confirmed. The first pack is a one-time welcome offer.', style: FrText.body(size: 12)),
            const SizedBox(height: 24),
            Text('History', style: FrText.display(size: 24)),
            const SizedBox(height: 10),
            if (s.tx.isEmpty) FrCard(child: Row(children: [const Icon(Icons.receipt_long_outlined, color: FrColors.muted), const SizedBox(width: 12), Expanded(child: Text('Top-ups, unlocked chapters and subscriptions will be listed here.', style: FrText.body(size: 13)))])),
            if (s.tx.isNotEmpty)
              FrCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  for (final t in s.tx)
                    ListTile(
                      leading: Container(width: 40, height: 40, decoration: const BoxDecoration(color: FrColors.chip, shape: BoxShape.circle), child: Icon(switch (t.kind) { 'topup' => Icons.add_rounded, 'unlock' => Icons.lock_open_rounded, 'bonus' => Icons.local_fire_department_rounded, 'gift' => Icons.card_giftcard_rounded, 'sub' => Icons.workspace_premium_rounded, _ => Icons.trending_up_rounded }, size: 19, color: FrColors.ink)),
                      title: Text(switch (t.kind) { 'topup' => 'ZUBA top-up', 'unlock' => 'Chapter unlocked', 'bonus' => 'Daily check-in', 'gift' => 'Gift to author', 'sub' => 'Subscription', 'earn' => 'Chapter sale', 'earn_ngn' => 'Tier earning', _ => 'Wallet' }, style: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w800)),
                      subtitle: Text('${t.note} · ${ago(t.at)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 11.5)),
                      trailing: Text(t.kind == 'sub' || t.kind == 'earn_ngn' ? '\$${(t.amount / 100).toStringAsFixed(2)}' : '${t.amount > 0 ? '+' : ''}${t.amount}', style: FrText.body(size: 14, color: t.amount < 0 ? FrColors.ink : const Color(0xFF12724A), weight: FontWeight.w800)),
                    ),
                ]),
              ),
          ]),
        ),
      );
      },
    );
  }
}
