import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../state/app_state.dart';
import '../growth/growth.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _s = AppState.I;
  late final _fresh = {for (final n in _s.notifications) if (!n.read) n};

  @override
  void initState() {
    super.initState();
    for (final n in _s.notifications) {
      n.read = true;
    }
    _s.syncRead();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: FrColors.ink,
          onRefresh: () async {
            await _s.refresh();
            if (mounted) setState(() {});
          },
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text('Notifications', style: FrText.display(size: 28))]),
            const SizedBox(height: 18),
            if (_s.notifications.isEmpty) const EmptyState(Icons.notifications_none_rounded, 'You are all caught up', 'New chapters, likes, comments and subscription reminders show up here.'),
            for (final n in _s.notifications)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: () => openNotification(context, n),
                  behavior: HitTestBehavior.opaque,
                  child: FrCard(
                  child: Row(children: [
                    Container(width: 44, height: 44, decoration: BoxDecoration(color: _fresh.contains(n) ? FrColors.ink : FrColors.chip, shape: BoxShape.circle), child: Icon(n.icon, color: _fresh.contains(n) ? Colors.white : FrColors.ink, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n.text, style: FrText.body(size: 13.5, color: FrColors.ink, weight: FontWeight.w600)), const SizedBox(height: 3), Text(ago(n.at), style: FrText.body(size: 11.5))])),
                  ]),
                ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
