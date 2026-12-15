import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/app_state.dart';
import 'theme.dart';
import 'widgets/common.dart';

/// Opens the secure checkout in the browser, then waits here until the server confirms the payment.
/// Coins, VIP and subscriptions are only ever delivered by the server after the payment is confirmed, never by the app.
Future<bool> payFlow(BuildContext context, Map<String, dynamic> body) async {
  final s = AppState.I;
  final p = await s.startPayment(body);
  if (p == null) {
    if (context.mounted) toast(context, s.lastError ?? 'Could not start the payment.');
    return false;
  }
  final ok = await launchUrl(Uri.parse(p.url), mode: LaunchMode.externalApplication);
  if (!ok) {
    if (context.mounted) toast(context, 'Could not open the payment page.');
    return false;
  }
  if (!context.mounted) return false;
  final paid = await showDialog<bool>(context: context, barrierDismissible: false, builder: (_) => _PayWait(ref: p.ref));
  if (paid == true) await s.refresh();
  return paid == true;
}

class _PayWait extends StatefulWidget {
  const _PayWait({required this.ref});
  final String ref;
  @override
  State<_PayWait> createState() => _PayWaitState();
}

class _PayWaitState extends State<_PayWait> with WidgetsBindingObserver {
  Timer? _t;
  int _tries = 0;
  bool _busy = false;
  String _msg = 'Finish paying in your browser. This closes by itself when your payment is confirmed.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _t = Timer.periodic(const Duration(seconds: 3), (_) => _check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    _t?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _check({bool manual = false}) async {
    if (_busy || !mounted) return;
    _busy = true;
    final st = await AppState.I.payStatus(widget.ref);
    _busy = false;
    if (!mounted) return;
    if (st == 'paid') {
      _t?.cancel();
      Navigator.of(context).pop(true);
      return;
    }
    if (st == 'mismatch') {
      _t?.cancel();
      setState(() => _msg = 'The amount paid did not match this order. Contact support with your payment reference.');
      return;
    }
    if (++_tries > 200) {
      _t?.cancel();
      setState(() => _msg = 'Still waiting. If you were charged, your purchase will appear within a few minutes.');
    } else if (manual) {
      setState(() => _msg = 'Not confirmed yet. If you have paid, give it a few seconds.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('Waiting for payment', style: FrText.display(size: 22)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 4),
        const SizedBox(width: 34, height: 34, child: CircularProgressIndicator(strokeWidth: 3)),
        const SizedBox(height: 16),
        Text(_msg, textAlign: TextAlign.center, style: FrText.body(size: 13.5)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        TextButton(onPressed: () => _check(manual: true), child: const Text('I have paid')),
      ],
    );
  }
}
