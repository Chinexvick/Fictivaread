import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../growth/growth.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import 'author_api.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  @override
  void initState() {
    super.initState();
    AuthorApi.I.refresh();
  }

  Widget _kpi(IconData i, String label, String value, {String? sub}) => Container(
        width: 150,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: FrColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Container(width: 30, height: 30, decoration: const BoxDecoration(color: FrColors.chip, shape: BoxShape.circle), child: Icon(i, size: 16, color: FrColors.ink)), const SizedBox(width: 8), Expanded(child: Text(label, maxLines: 2, style: FrText.body(size: 10.5)))]),
          const SizedBox(height: 10),
          Text(value, style: FrText.display(size: 21)),
          if (sub != null) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 10.5, color: FrColors.ink, weight: FontWeight.w700)),
        ]),
      );

  void _withdraw() {
    final a = AuthorApi.I;
    final amt = TextEditingController(text: (a.e('available') / 100).toStringAsFixed(2));
    var busy = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(22, 4, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Withdraw earnings', style: FrText.display(size: 24)),
            const SizedBox(height: 4),
            Text('Available ${usd(a.e('available'))} · Minimum ${usd(a.e('minWithdraw'))}', style: FrText.body(size: 12.5)),
            const SizedBox(height: 14),
            if (a.method == null)
              Text('Add a payout method first.', style: FrText.body(size: 13, color: FrColors.orchid, weight: FontWeight.w800))
            else ...[
              Text('To ${a.method!['kind'].toString().replaceFirst('paypal', 'PayPal').replaceFirst('payoneer', 'Payoneer').replaceFirst('bank', 'Bank transfer')} · ${a.method!['hint']} (${a.method!['holder']})', style: FrText.body(size: 12.5, color: FrColors.ink)),
              const SizedBox(height: 10),
              TextField(controller: amt, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(prefixText: '\$ ')),
            ],
            const SizedBox(height: 12),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: FrColors.chip, borderRadius: BorderRadius.circular(14)), child: Text('Use the account details of the country you live in, so the transfer reaches you. Payments are made manually between the 1st and 30th day after you place a withdrawal. Stages: Confirmed, Processing (after 5 days), Approved, then Paid. You will get an email at each important step.', style: FrText.body(size: 12, color: FrColors.ink))),
            const SizedBox(height: 16),
            PillButton(
              label: a.method == null ? 'Add payout method' : 'Request withdrawal',
              loading: busy,
              onPressed: () async {
                if (a.method == null) {
                  Navigator.pop(ctx);
                  _method();
                  return;
                }
                final cents = ((double.tryParse(amt.text.trim()) ?? 0) * 100).round();
                if (cents <= 0) return toast(ctx, 'Enter an amount.');
                if (cents < a.e('minWithdraw')) return toast(ctx, 'The minimum withdrawal is ${usd(a.e('minWithdraw'))}.');
                if (cents > a.e('available')) return toast(ctx, 'You only have ${usd(a.e('available'))} available to withdraw.');
                set(() => busy = true);
                final err = await a.run('withdraw', {'amount': cents});
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (mounted) toast(context, err ?? 'Withdrawal requested. We will notify you when it is paid.');
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _method() {
    final a = AuthorApi.I;
    var kind = (a.method?['kind'] ?? 'paypal') as String;
    final holder = TextEditingController(text: (a.method?['holder'] ?? a.kyc?['legal_name'] ?? '') as String), email = TextEditingController(), bank = TextEditingController(), number = TextEditingController();
    var busy = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(22, 4, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Payout method', style: FrText.display(size: 24)),
            const SizedBox(height: 4),
            Text('The account name must match the legal name on your author details.', style: FrText.body(size: 12.5)),
            const SizedBox(height: 6),
            Text('Use a local bank account or mobile money from your own country. In Nigeria, use a Nigerian bank or mobile money, not Payoneer or PayPal.', style: FrText.body(size: 12.5)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [for (final (k, l) in [('paypal', 'PayPal'), ('payoneer', 'Payoneer'), ('bank', 'Bank transfer')]) FrChip(l, selected: kind == k, onTap: () => set(() => kind = k))]),
            const SizedBox(height: 12),
            TextField(controller: holder, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Account holder name')),
            const SizedBox(height: 10),
            if (kind == 'bank') ...[
              TextField(controller: bank, decoration: const InputDecoration(labelText: 'Bank name')),
              const SizedBox(height: 10),
              TextField(controller: number, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Account number')),
            ] else
              TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: kind == 'paypal' ? 'PayPal email' : 'Payoneer email')),
            const SizedBox(height: 16),
            PillButton(
              label: 'Save payout method',
              loading: busy,
              onPressed: () async {
                set(() => busy = true);
                final err = await a.run('method', {'kind': kind, 'holder': holder.text.trim(), 'email': email.text.trim(), 'bank': bank.text.trim(), 'number': number.text.trim()});
                if (!ctx.mounted) return;
                if (err != null) {
                  set(() => busy = false);
                  toast(context, err);
                  return;
                }
                Navigator.pop(ctx);
                if (mounted) toast(context, 'Payout method saved');
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AuthorApi.I;
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) {
        final now = DateTime.now();
        String ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
        int month(String key) => a.series.where((s) => s['ym'] == key).fold<int>(0, (x, s) => x + (s['cents'] as num).toInt());
        final cur = month(ym(now)), prev = month(ym(DateTime(now.year, now.month - 1)));
        final pct = prev == 0 ? null : ((cur - prev) * 100 / prev);
        final top = a.perBook.isEmpty ? null : (List<Map<String, dynamic>>.from(a.perBook)..sort((x, y) => (y['cents'] as num).compareTo(x['cents'] as num))).first;
        final coinCents = a.e('coins') * a.e('coinNaira') * a.e('sharePct') ~/ 100, tierCents = a.e('naira') * a.e('sharePct') ~/ 100;
        final total = a.e('share');
        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: a.refresh,
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
                Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Expanded(child: Text('Earnings', style: FrText.display(size: 28)))]),
                const SizedBox(height: 4),
                Text('Your stories create value. Here\'s your earnings overview.', style: FrText.body(size: 12.5)),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [FrColors.plum, FrColors.plumDeep], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(28)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Available to withdraw', style: FrText.body(size: 13, color: Colors.white70)),
                    Text(usd(a.e('available')), style: FrText.display(size: 40, color: Colors.white)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: PillButton(label: 'Withdraw', icon: Icons.south_west_rounded, style: PillStyle.outline, onPressed: _withdraw)),
                      const SizedBox(width: 10),
                      Expanded(child: PillButton(label: 'Payout method', icon: Icons.account_balance_rounded, style: PillStyle.plum, onPressed: _method)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _kpi(Icons.savings_rounded, 'Total Lifetime Earnings', usd(total)),
                    _kpi(Icons.calendar_month_rounded, 'Current Month Earnings', usd(cur), sub: pct == null ? null : '${pct >= 0 ? '↑' : '↓'} ${pct.abs().toStringAsFixed(1)}%'),
                    _kpi(Icons.event_repeat_rounded, 'Previous Month Earnings', usd(prev)),
                    _kpi(Icons.hourglass_bottom_rounded, 'Pending Earnings', usd(a.e('requested'))),
                    _kpi(Icons.star_rounded, 'Highest-Earning Book', top == null ? '—' : usd((top['cents'] as num)), sub: top == null ? null : top['title'] as String),
                  ]),
                ),
                const SizedBox(height: 14),
                FrCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Earnings Overview', style: FrText.display(size: 19)),
                    Text('Last 6 months', style: FrText.body(size: 11.5)),
                    const SizedBox(height: 12),
                    SizedBox(height: 150, width: double.infinity, child: a.series.isEmpty ? Center(child: Text('Your earnings will appear here once readers start unlocking chapters.', textAlign: TextAlign.center, style: FrText.body(size: 12.5))) : CustomPaint(painter: _LinePainter([for (final s in a.series) (s['m'] as String, (s['cents'] as num).toInt())]))),
                  ]),
                ),
                const SizedBox(height: 14),
                FrCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Revenue Allocation', style: FrText.display(size: 19)),
                    const SizedBox(height: 12),
                    Row(children: [
                      SizedBox(width: 120, height: 120, child: CustomPaint(painter: _DonutPainter([coinCents.toDouble(), tierCents.toDouble()]), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(usdShort(total), style: FrText.display(size: 17)), Text('Total', style: FrText.body(size: 10))])))),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(children: [
                          _leg(FrColors.plum, 'Chapter unlocks and tips', usd(coinCents)),
                          _leg(FrColors.orchid, 'Monthly tier subscriptions', usd(tierCents)),
                          const SizedBox(height: 6),
                          Text('You keep ${a.e('sharePct')}% of net revenue.', style: FrText.body(size: 11)),
                        ]),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                FrCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('My Books & Earnings', style: FrText.display(size: 19)),
                    const SizedBox(height: 8),
                    if (a.perBook.isEmpty) Text('No published books yet.', style: FrText.body(size: 12.5)),
                    for (final b in a.perBook) Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [Expanded(child: Text(b['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w700))), Text(usd((b['cents'] as num)), style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w800))])),
                  ]),
                ),
                const SizedBox(height: 14),
                FrCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text('Payment Information', style: FrText.display(size: 19))), GestureDetector(onTap: _method, child: Text('Manage', style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800)))]),
                    const SizedBox(height: 10),
                    Row(children: [for (final (k, l, i) in [('paypal', 'PayPal', Icons.payments_rounded), ('payoneer', 'Payoneer', Icons.donut_large_rounded), ('bank', 'Bank Transfer', Icons.account_balance_rounded)]) Expanded(child: _pm(l, i, a.method?['kind'] == k))]),
                    if (a.method != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${a.method!['holder']} · ${a.method!['hint']}', style: FrText.body(size: 12, color: FrColors.ink))),
                  ]),
                ),
                const SizedBox(height: 14),
                FrCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Payment History', style: FrText.display(size: 19)),
                    const SizedBox(height: 8),
                    if (a.payouts.isEmpty) Text('No withdrawals yet.', style: FrText.body(size: 12.5)),
                    for (final p in a.payouts)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${usd(p['amount'] as num)} · ${p['kind']}', style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w700)), Text(ago(DateTime.tryParse('${p['created_at']}') ?? DateTime.now()), style: FrText.body(size: 11))])),
                          _status('${p['status']}'),
                        ]),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _status(String s) {
    final (c, l) = switch (s) { 'paid' => (const Color(0xFF1E8E4F), 'Paid'), 'requested' => (const Color(0xFFC77700), 'Confirmed'), 'processing' => (const Color(0xFF7A3FD1), 'Processing'), 'approved' => (const Color(0xFF2E6BD1), 'Approved'), 'rejected' => (const Color(0xFFB3261E), 'Declined'), _ => (FrColors.muted, s) };
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)), child: Text(l, style: FrText.body(size: 11, color: c, weight: FontWeight.w800)));
  }

  Widget _leg(Color c, String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)), const SizedBox(width: 8), Expanded(child: Text(l, style: FrText.body(size: 11.5, color: FrColors.ink))), Text(v, style: FrText.body(size: 11.5, color: FrColors.ink, weight: FontWeight.w800))]));

  Widget _pm(String l, IconData i, bool active) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: active ? FrColors.chip : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: active ? FrColors.ink : FrColors.line)),
        child: Column(children: [Icon(i, color: FrColors.ink), const SizedBox(height: 4), Text(l, style: FrText.body(size: 11, color: FrColors.ink, weight: FontWeight.w800)), Text(active ? '● Active' : 'Not set', style: FrText.body(size: 9.5, color: active ? const Color(0xFF1E8E4F) : FrColors.muted))]),
      );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.pts);
  final List<(String, int)> pts;
  @override
  void paint(Canvas c, Size s) {
    final maxV = math.max(1, pts.map((p) => p.$2).reduce(math.max)).toDouble();
    final dx = pts.length == 1 ? 0.0 : (s.width - 20) / (pts.length - 1);
    Offset pt(int i) => Offset(10 + i * dx, 8 + (s.height - 34) * (1 - pts[i].$2 / maxV));
    final line = Paint()..color = FrColors.plum..strokeWidth = 2.4..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    final fill = Path.from(path)..lineTo(pt(pts.length - 1).dx, s.height - 22)..lineTo(pt(0).dx, s.height - 22)..close();
    c.drawPath(fill, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [FrColors.orchid.withValues(alpha: .28), FrColors.orchid.withValues(alpha: 0)]).createShader(Offset.zero & s));
    c.drawPath(path, line);
    for (var i = 0; i < pts.length; i++) {
      c.drawCircle(pt(i), 4, Paint()..color = FrColors.plum);
      final tp = TextPainter(text: TextSpan(text: pts[i].$1, style: FrText.body(size: 10.5)), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, Offset(pt(i).dx - tp.width / 2, s.height - 16));
      final vp = TextPainter(text: TextSpan(text: usdShort(pts[i].$2), style: FrText.body(size: 9.5, color: FrColors.ink, weight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
      vp.paint(c, Offset((pt(i).dx - vp.width / 2).clamp(0, s.width - vp.width), pt(i).dy - 17));
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter o) => o.pts != pts;
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.v);
  final List<double> v;
  @override
  void paint(Canvas c, Size s) {
    final rect = Rect.fromLTWH(8, 8, s.width - 16, s.height - 16);
    final total = v.fold<double>(0, (a, b) => a + b);
    final cols = [FrColors.plum, FrColors.orchid];
    if (total <= 0) {
      c.drawArc(rect, 0, math.pi * 2, false, Paint()..color = FrColors.chip..style = PaintingStyle.stroke..strokeWidth = 16);
      return;
    }
    var a = -math.pi / 2;
    for (var i = 0; i < v.length; i++) {
      final sw = v[i] / total * math.pi * 2;
      c.drawArc(rect, a, sw, false, Paint()..color = cols[i]..style = PaintingStyle.stroke..strokeWidth = 16);
      a += sw;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => o.v != v;
}
