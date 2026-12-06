import 'package:flutter/material.dart';
import '../growth/growth.dart';
import 'package:flutter/services.dart';
import '../../core/images.dart';
import '../../core/pick.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import '../../state/app_state.dart';
import '../groups/groups_screen.dart';
import '../author/author_hub.dart';
import '../auth/login_screen.dart';
import '../../data/places.dart';
import '../auth/setup_flow.dart';
import '../community/community_screen.dart';
import 'extras.dart';
import 'notifications_screen.dart';
import 'wallet_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static Future<bool> _confirm(BuildContext c, String title, String body, String yes) async =>
      await showDialog<bool>(context: c, builder: (d) => AlertDialog(title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(yes))])) ??
      false;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        void go(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
        Widget item(IconData i, String t, VoidCallback f, {String? value, Color? color, Widget? badge}) => InkWell(
              onTap: f,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                child: Row(children: [
                  Icon(i, color: color ?? FrColors.ink, size: 23),
                  const SizedBox(width: 16),
                  Expanded(child: Text(t, style: FrText.body(size: 15, color: color ?? FrColors.text, weight: FontWeight.w500))),
                  if (badge != null) badge,
                  if (value != null) Text(value, style: FrText.body(size: 13, color: color ?? FrColors.muted, weight: FontWeight.w600)),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, color: FrColors.muted, size: 20),
                ]),
              ),
            );
        Future<void> signOut() async {
          if (await _confirm(context, 'Sign out?', 'Your library and ZUBA stay safe on your account.', 'Sign out')) {
            s.signOut();
            if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
          }
        }

        Future<void> delete() async {
          if (!await _confirm(context, 'Switch off your account?', 'This turns your account off so you can no longer sign in. Your records are kept safely. It cannot be undone by you; contact support to return. Your profile, library, ZUBA, posts and any stories you published. It cannot be undone.', 'Delete forever')) return;
          final ok = await s.deleteAccount();
          if (!context.mounted) return;
          toast(context, ok ? 'Your account was deleted.' : (s.lastError ?? 'Could not delete the account.'));
          if (ok) Navigator.of(context).popUntil((r) => r.isFirst);
        }

        return Scaffold(
          body: RefreshIndicator(
            color: FrColors.plum,
            onRefresh: s.refresh,
            child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
              Container(
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FrColors.plumDeep, FrColors.plum, Color(0xFFB02A5C)]), borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
                padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 16, 18, 62),
                child: Row(children: [
                  GestureDetector(onTap: () => go(s.guest && AppState.online ? const LoginScreen() : const EditProfileScreen()), child: Avatar(s.guest ? 'Guest' : s.name, size: 68, ring: true)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(child: Text(s.guest ? 'Visitor' : s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 22, color: Colors.white))),
                        if (s.vip) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.workspace_premium_rounded, color: FrColors.gold, size: 20)),
                      ]),
                      if (!s.guest) Padding(padding: const EdgeInsets.only(top: 3), child: RoleBadge(author: s.isAuthor)),
                      const SizedBox(height: 3),
                      if (s.memberId.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: s.memberId));
                            toast(context, 'Member ID copied');
                          },
                          child: Row(children: [Text('ID: ${s.memberId}  ', style: FrText.body(size: 13, color: Colors.white70)), const Icon(Icons.copy_rounded, size: 13, color: Colors.white70)]),
                        )
                      else
                        Text(s.guest ? 'Log in to save your library and earn ZUBA' : s.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 12.5, color: Colors.white70)),
                      if (s.streak > 0) Padding(padding: const EdgeInsets.only(top: 3), child: Row(children: [const Icon(Icons.local_fire_department_rounded, size: 15, color: FrColors.gold), Text(' ${s.streak}-day streak', style: FrText.body(size: 12, color: Colors.white, weight: FontWeight.w600))])),
                    ]),
                  ),
                  GestureDetector(
                    onTap: () => go(s.guest && AppState.online ? const LoginScreen() : const EditProfileScreen()),
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white70)), child: Text(s.guest && AppState.online ? 'Login' : 'Edit', style: FrText.body(size: 13, color: Colors.white, weight: FontWeight.w600))),
                  ),
                ]),
              ),
              Transform.translate(
                offset: const Offset(0, -46),
                child: Column(children: [
                  FrCard(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    onTap: () => go(const WalletScreen()),
                    child: Column(children: [
                      Row(children: [Expanded(child: Text('My Wallet', style: FrText.display(size: 19))), Text('Detail', style: FrText.body(size: 13)), const Icon(Icons.chevron_right_rounded, size: 18, color: FrColors.muted)]),
                      const SizedBox(height: 12),
                      Row(children: [
                        const ZubaIcon(color: Color(0xFFF2A900), size: 26),
                        const SizedBox(width: 8),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${s.coins}', style: FrText.body(size: 18, color: FrColors.text, weight: FontWeight.w700, height: 1.1)), Text('Coins', style: FrText.body(size: 11.5))]),
                        const SizedBox(width: 22),
                        const Icon(Icons.confirmation_number_rounded, color: FrColors.orchid, size: 26),
                        const SizedBox(width: 8),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${s.bonus}', style: FrText.body(size: 18, color: FrColors.text, weight: FontWeight.w700, height: 1.1)), Text('Bonus', style: FrText.body(size: 11.5))]),
                        const Spacer(),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11), decoration: BoxDecoration(gradient: const LinearGradient(colors: [FrColors.orchid, FrColors.plum]), borderRadius: BorderRadius.circular(30)), child: Text('TOP UP', style: FrText.body(size: 13, color: Colors.white, weight: FontWeight.w700))),
                      ]),
                    ]),
                  ),
                  GestureDetector(
                    onTap: () => go(const VipScreen()),
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFF1E0710), FrColors.plumDeep])),
                      child: Row(children: [
                        const Icon(Icons.diamond_outlined, color: FrColors.gold),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Subscription Centre', style: FrText.body(size: 15, color: FrColors.gold, weight: FontWeight.w700)), Text(s.vip ? 'VIP is active. Claim your daily bonus.' : 'More benefits than from top-up', style: FrText.body(size: 12, color: Colors.white70))])),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7), decoration: BoxDecoration(color: FrColors.gold, borderRadius: BorderRadius.circular(30)), child: Text('GO', style: FrText.body(size: 12.5, color: FrColors.plumDeep, weight: FontWeight.w800))),
                      ]),
                    ),
                  ),
                  item(Icons.mail_outline_rounded, 'Inbox', () => go(const NotificationsScreen()), badge: s.unread > 0 ? Container(margin: const EdgeInsets.only(right: 6), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFE5234F), borderRadius: BorderRadius.circular(10)), child: Text('${s.unread}', style: FrText.body(size: 11, color: Colors.white, weight: FontWeight.w700))) : null),
                  item(Icons.edit_outlined, 'Author Centre', () => go(const AuthorCenter()), value: s.mine.isEmpty ? null : '${s.mine.length}'),
                  item(Icons.card_giftcard_rounded, 'Earn Rewards', () => go(const RewardsScreen()), badge: s.checkedIn ? null : const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.redeem_rounded, color: FrColors.orchid, size: 20))),
                  item(Icons.groups_rounded, 'Groups', () => go(const GroupsScreen())),
                  item(Icons.diamond_outlined, 'Gems', () => go(const GemsScreen()), value: '${s.gems}', color: const Color(0xFF1AA7C4)),
                  item(Icons.lock_clock_outlined, 'Wait For Free Chapter', () => go(const WaitFreeScreen())),
                  item(Icons.forum_outlined, 'Community', () => go(const CommunityScreen())),
                  item(Icons.people_outline_rounded, 'Following', () => _following(context), value: s.following.isEmpty ? null : '${s.following.length}'),
                  item(Icons.rate_review_outlined, 'My Reviews', () => go(const MyReviewsScreen())),
                  item(Icons.chat_bubble_outline_rounded, 'My Comments', () => go(const MyCommentsScreen())),
                  item(Icons.insights_rounded, 'Reading Statistics', () => go(const StatsScreen())),
                  item(Icons.military_tech_outlined, 'Badges', () => _badges(context), value: '${s.badges.where((b) => b.$4).length}/${s.badges.length}'),
                  item(Icons.language_rounded, 'Language', () => go(const LanguageScreen()), value: s.language),
                  item(Icons.support_agent_rounded, 'Customer Support', () => go(const SupportScreen())),
                  item(Icons.settings_outlined, 'Settings', () => go(SettingsScreen(onSignOut: signOut, onDelete: delete))),
                  if (s.guest) item(Icons.login_rounded, 'Log in or sign up', () => go(const LoginScreen())) else item(Icons.logout_rounded, 'Log out', signOut, color: const Color(0xFFD64545)),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  void _badges(BuildContext c) => showModalBottomSheet(
        context: c,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Badges', style: FrText.display(size: 24)),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final (icon, title, how, got) in AppState.I.badges)
                Tooltip(
                  message: how,
                  child: Container(
                    width: (MediaQuery.of(c).size.width - 70) / 4,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(color: got ? Colors.white : FrColors.chip, borderRadius: BorderRadius.circular(18), border: Border.all(color: got ? FrColors.plum : FrColors.line)),
                    child: Column(children: [Icon(got ? icon : Icons.lock_outline_rounded, color: got ? FrColors.plum : const Color(0xFFBFA5AE)), const SizedBox(height: 5), Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.body(size: 10.5, color: got ? FrColors.text : FrColors.muted, weight: FontWeight.w600))]),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            Text('Press and hold a badge to see how to earn it.', style: FrText.body(size: 12)),
          ]),
        ),
      );

  void _following(BuildContext c) => showModalBottomSheet(
        context: c,
        builder: (_) => ListenableBuilder(
          listenable: AppState.I,
          builder: (ctx, _) => ListView(padding: const EdgeInsets.fromLTRB(22, 0, 22, 26), shrinkWrap: true, children: [
            Text('Following', style: FrText.display(size: 24)),
            const SizedBox(height: 8),
            for (final a in AppState.I.following.toList())
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () {
                  Navigator.pop(ctx);
                  openAuthor(c, a);
                },
                leading: Avatar(a, size: 46),
                title: Text(a, style: FrText.body(size: 15, color: FrColors.text, weight: FontWeight.w700)),
                subtitle: Text('${compact(AppState.I.followersOf(a))} followers', style: FrText.body(size: 12)),
                trailing: FollowPill(a),
              ),
            if (AppState.I.following.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text('You are not following anyone yet. Tap an author on Discover to follow them.', style: FrText.body())),
          ]),
        ),
      );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _s = AppState.I;
  late final _n = TextEditingController(text: _s.name), _b = TextEditingController(text: _s.bio);
  late String? _avatar = _s.avatar;
  late final _full = TextEditingController(text: _s.fullName), _region = TextEditingController(text: _s.region);
  late String _country = _s.country;
  bool _busy = false;
  late final bool _locked = !_s.guest && _s.fullName.isNotEmpty && _s.name.isNotEmpty;

  Future<void> _save() async {
    final name = _n.text.trim();
    if (name.length < 2) return toast(context, 'Your name needs at least 2 characters.');
    setState(() => _busy = true);
    final err = await _s.updateProfile(newName: name, newBio: _b.text.trim(), newAvatar: _avatar, newFullName: _full.text.trim(), newCountry: _country, newRegion: _region.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return toast(context, err);
    Navigator.pop(context);
    toast(context, 'Profile updated');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          Row(children: [IconCircle(Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text('Edit profile', style: FrText.display(size: 28))]),
          const SizedBox(height: 24),
          Center(child: Avatar(_s.name, size: 112, ring: true, pic: _avatar)),
          const SizedBox(height: 14),
          Center(
            child: GestureDetector(
              onTap: () async {
                final id = await pickAndUpload(context, maxWidth: 500);
                if (id != null) setState(() => _avatar = id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: FrColors.line)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.photo_camera_outlined, size: 17), const SizedBox(width: 6), Text('Upload a photo', style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800))]),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text('Full name (private)', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          TextField(controller: _full, readOnly: _locked, maxLength: 80, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Your real name', counterText: '')),
          const SizedBox(height: 18),
          Text('Pen name', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          TextField(controller: _n, readOnly: _locked, maxLength: 40, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Shown on your posts and stories', counterText: '')),
          const SizedBox(height: 18),
          if (_locked) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Your pen name and full name are locked. To change them, contact info@fictivaread.com.', style: FrText.body(size: 12))),
          const SizedBox(height: 10),
          Text('Bio', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          TextField(controller: _b, maxLines: 3, maxLength: 300, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'What do you read or write?')),
          const SizedBox(height: 6),
          Text('Country', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          PickerField(
            value: _country,
            hint: 'Choose your country',
            icon: Icons.public_rounded,
            onTap: () async {
              final v = await pickFrom(context, 'Your country', countries);
              if (v != null) {
                setState(() {
                  if (v != _country) _region.clear();
                  _country = v;
                });
              }
            },
          ),
          const SizedBox(height: 18),
          Text('State or region', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (regions[_country] != null)
            PickerField(
              value: _region.text,
              hint: 'Choose your state',
              icon: Icons.place_outlined,
              onTap: () async {
                final v = await pickFrom(context, 'Your state', regions[_country]!);
                if (v != null) setState(() => _region.text = v);
              },
            )
          else
            TextField(controller: _region, maxLength: 60, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'e.g. Nairobi County', counterText: '')),
          const SizedBox(height: 22),
          PillButton(label: 'Save changes', loading: _busy, onPressed: _save),
        ]),
      ),
    );
  }
}
