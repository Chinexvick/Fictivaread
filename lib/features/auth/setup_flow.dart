import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/guidelines_dialog.dart';
import '../../core/images.dart';
import '../../core/pick.dart';
import '../../core/theme.dart';
import '../../core/world_picker.dart';
import '../../data/world.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/places.dart';
import '../../state/app_state.dart';
import '../home/home_screen.dart';

/// Searchable picker used for country and state.
Future<String?> pickFrom(BuildContext context, String title, List<String> items) {
  var q = '';
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) {
        final list = items.where((c) => c.toLowerCase().contains(q.toLowerCase())).toList();
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * .78,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: FrText.display(size: 26)),
                const SizedBox(height: 12),
                TextField(autofocus: false, onChanged: (v) => set(() => q = v), decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search_rounded))),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                itemCount: list.length,
                itemBuilder: (_, i) => ListTile(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), title: Text(list[i], style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w700)), onTap: () => Navigator.pop(ctx, list[i])),
              ),
            ),
          ]),
        );
      },
    ),
  );
}

class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.value, required this.hint, required this.icon, required this.onTap});
  final String value, hint;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: FrColors.line)),
          child: Row(children: [
            Icon(icon, color: FrColors.ink, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(value.isEmpty ? hint : value, style: FrText.body(size: 15, color: value.isEmpty ? const Color(0xFFA79FAC) : FrColors.ink, weight: value.isEmpty ? FontWeight.w500 : FontWeight.w700))),
            const Icon(Icons.expand_more_rounded, color: FrColors.muted),
          ]),
        ),
      );
}

/// First-run profile setup for new members: name, photo, place, tastes, and a welcome card.
class SetupFlow extends StatefulWidget {
  const SetupFlow({super.key});
  @override
  State<SetupFlow> createState() => _SetupFlowState();
}

class _SetupFlowState extends State<SetupFlow> {
  final _s = AppState.I;
  final _page = PageController();
  late final _full = TextEditingController(text: _s.fullName), _pen = TextEditingController(text: _s.name == 'Reader' ? '' : _s.name), _bio = TextEditingController(text: _s.bio), _state = TextEditingController(text: _s.region);
  late String? _avatar = _s.avatar;
  late String _country = _s.country;
  late final _genres = <String>{..._s.favGenres};
  String _role = 'Reader';
  int _i = 0;
  bool _busy = false;
  static const _steps = 6;

  @override
  void initState() {
    super.initState();
    for (final c in [_full, _pen]) {
      c.addListener(() => setState(() {}));
    }
  }

  bool get _canNext => switch (_i) { 0 => _full.text.trim().length >= 2 && _pen.text.trim().length >= 2, 3 => _genres.length >= 3, _ => true };

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_i == 0) {
      // Save the name early so a taken pen name is caught on this step.
      setState(() => _busy = true);
      final err = await _s.updateProfile(newName: _pen.text.trim(), newFullName: _full.text.trim());
      if (!mounted) return;
      setState(() => _busy = false);
      if (err != null) return toast(context, err);
    }
    if (_i == 4) {
      setState(() => _busy = true);
      final err = await _s.updateProfile(newAvatar: _avatar, newBio: _bio.text.trim(), newCountry: _country, newRegion: _state.text.trim(), genres: _genres.toList(), done: true);
      if (!mounted) return;
      setState(() => _busy = false);
      if (err != null) return toast(context, err);
      if (!_s.guest && !_s.guidelinesOk) {
        if (!await showGuidelinesAgree(context, author: false) || !mounted) return;
      }
    }
    if (_i == _steps - 1) {
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
      return;
    }
    setState(() => _i++);
    _page.animateToPage(_i, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  void _back() {
    if (_i == 0 || _i == _steps - 1) return;
    setState(() => _i--);
    _page.animateToPage(_i, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  Widget _step(String kicker, String title, String sub, List<Widget> children) => ListView(padding: const EdgeInsets.fromLTRB(24, 18, 24, 24), children: [
        Text(kicker.toUpperCase(), style: FrText.body(size: 11.5, color: FrColors.plum, weight: FontWeight.w800).copyWith(letterSpacing: 2)),
        const SizedBox(height: 10),
        Text(title, style: FrText.display(size: 38)),
        const SizedBox(height: 10),
        Text(sub, style: FrText.body(size: 15)),
        const SizedBox(height: 26),
        ...children,
      ]);

  Widget _lab(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w800)));

  @override
  Widget build(BuildContext context) {
    final last = _i == _steps - 1;
    final states = regions[_country];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _back(),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .6, 1], colors: [Colors.white, FrColors.paper, FrColors.lavender])),
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  AnimatedOpacity(duration: const Duration(milliseconds: 200), opacity: _i == 0 || last ? 0 : 1, child: IconCircle(Icons.arrow_back_rounded, onTap: _back)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Row(children: [
                      for (var n = 0; n < _steps; n++)
                        Expanded(child: AnimatedContainer(duration: const Duration(milliseconds: 300), height: 5, margin: const EdgeInsets.symmetric(horizontal: 2.5), decoration: BoxDecoration(color: n <= _i ? FrColors.ink : FrColors.line, borderRadius: BorderRadius.circular(4)))),
                    ]),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(width: 44, child: Text('${_i + 1}/$_steps', textAlign: TextAlign.right, style: FrText.body(size: 12.5, color: FrColors.ink, weight: FontWeight.w800))),
                ]),
              ),
              Expanded(
                child: PageView(controller: _page, physics: const NeverScrollableScrollPhysics(), children: [
                  _step('Step one', 'First things\nfirst.', 'Your real name stays private. Your pen name is what readers see on posts and stories.', [
                    _lab('Full name'),
                    TextField(controller: _full, maxLength: 80, textCapitalization: TextCapitalization.words, autofillHints: const [AutofillHints.name], decoration: const InputDecoration(hintText: 'e.g. Adaeze Okonkwo', prefixIcon: Icon(Icons.badge_outlined), counterText: '')),
                    const SizedBox(height: 18),
                    _lab('Pen name'),
                    TextField(controller: _pen, maxLength: 40, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'e.g. Ada Writes', prefixIcon: Icon(Icons.alternate_email_rounded), counterText: '')),
                  ]),
                  _step('Step two', 'Put a face\nto the name.', 'Upload a photo or pick a look. You can change it any time.', [
                    Center(child: Avatar(_pen.text.trim().isEmpty ? 'You' : _pen.text.trim(), size: 148, ring: true, pic: _avatar).animate(key: ValueKey(_avatar)).scale(begin: const Offset(.9, .9), duration: 300.ms, curve: Curves.easeOutBack)),
                    const SizedBox(height: 18),
                    PillButton(
                      label: 'Upload a photo',
                      icon: Icons.photo_camera_outlined,
                      style: PillStyle.outline,
                      onPressed: () async {
                        final id = await pickAndUpload(context, maxWidth: 500);
                        if (id != null) setState(() => _avatar = id);
                      },
                    ),
                    const SizedBox(height: 22),
                    _lab('Or choose a picture'),
                    GridView.count(
                      crossAxisCount: 6,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: [
                        for (var p = 0; p < 24; p++)
                          GestureDetector(
                            onTap: () => setState(() => _avatar = 'p:$p'),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _avatar == 'p:$p' ? FrColors.ink : Colors.transparent, width: 2)),
                              child: ClipOval(child: Image.asset(Img.person(p), fit: BoxFit.cover, cacheWidth: 140)),
                            ),
                          ),
                      ],
                    ),
                  ]),
                  _step('Step three', 'Where are you\nreading from?', 'We use this to show stories and authors near you.', [
                    _lab('Country'),
                    PickerField(
                      value: _country.isEmpty ? '' : '${worldByName(_country)?.flag ?? '🌍'}  $_country',
                      hint: 'Choose your country',
                      icon: Icons.public_rounded,
                      onTap: () async {
                        final w = await pickWorld(context, title: 'Your country');
                        final v = w?.name;
                        if (v != null) {
                          setState(() {
                            if (v != _country) _state.clear();
                            _country = v;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    _lab('State or region'),
                    if (states != null)
                      PickerField(
                        value: _state.text,
                        hint: 'Choose your state',
                        icon: Icons.place_outlined,
                        onTap: () async {
                          final v = await pickFrom(context, 'Your state', states);
                          if (v != null) setState(() => _state.text = v);
                        },
                      )
                    else
                      TextField(controller: _state, maxLength: 60, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'e.g. Nairobi County', prefixIcon: Icon(Icons.place_outlined), counterText: '')),
                    const SizedBox(height: 18),
                    _lab('A line about you'),
                    TextField(controller: _bio, maxLines: 3, maxLength: 300, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Night reader. Slow-burn romance defender.')),
                  ]),
                  _step('Step four', 'What keeps you\nup at night?', 'Pick at least three. Your Discover page is built from these.', [
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (final (g, icon) in const [('Romance', Icons.favorite_rounded), ('Werewolf', Icons.nightlight_round), ('Fantasy', Icons.auto_awesome_rounded), ('Thriller', Icons.bolt_rounded), ('Mystery', Icons.search_rounded), ('Sci-Fi', Icons.rocket_launch_rounded), ('Historical', Icons.castle_rounded)])
                        GestureDetector(
                          onTap: () => setState(() => _genres.contains(g) ? _genres.remove(g) : _genres.add(g)),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(color: _genres.contains(g) ? FrColors.ink : Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: _genres.contains(g) ? FrColors.ink : FrColors.line)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 18, color: _genres.contains(g) ? const Color(0xFFF2C46A) : FrColors.ink), const SizedBox(width: 8), Text(g, style: FrText.body(size: 14.5, color: _genres.contains(g) ? Colors.white : FrColors.ink, weight: FontWeight.w800))]),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 18),
                    Text('${_genres.length} chosen${_genres.length < 3 ? ' · pick ${3 - _genres.length} more' : ''}', style: FrText.body(size: 13, color: FrColors.ink, weight: FontWeight.w700)),
                  ]),
                  _step('Step five', 'Reader, writer\nor both?', 'This only changes what we show you first. Everything stays open to you.', [
                    for (final (r, icon, sub) in const [('Reader', Icons.menu_book_rounded, 'I am here for the stories.'), ('Writer', Icons.edit_rounded, 'I have stories to publish.'), ('Both', Icons.all_inclusive_rounded, 'I read all night and write all day.')])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GestureDetector(
                          onTap: () => setState(() => _role = r),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(color: _role == r ? FrColors.ink : Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: _role == r ? FrColors.ink : FrColors.line)),
                            child: Row(children: [
                              Container(width: 46, height: 46, decoration: BoxDecoration(color: _role == r ? Colors.white12 : FrColors.chip, shape: BoxShape.circle), child: Icon(icon, color: _role == r ? Colors.white : FrColors.ink)),
                              const SizedBox(width: 14),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r, style: FrText.display(size: 21, color: _role == r ? Colors.white : FrColors.ink)), Text(sub, style: FrText.body(size: 13, color: _role == r ? Colors.white70 : FrColors.muted))])),
                              Icon(_role == r ? Icons.check_circle_rounded : Icons.circle_outlined, color: _role == r ? const Color(0xFFF2C46A) : const Color(0xFFCFC6D4)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                  _welcome(),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  PillButton(label: last ? (_role == 'Reader' ? 'Start reading' : 'Let\'s go') : (_i == 4 ? 'Finish' : 'Continue'), loading: _busy, onPressed: _canNext ? _next : null),
                  if (_i == 1 || _i == 2) TextButton(onPressed: _busy ? null : _next, child: Text('Skip for now', style: FrText.body(size: 13.5, color: FrColors.muted, weight: FontWeight.w700))) else const SizedBox(height: 8),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _welcome() => ListenableBuilder(
        listenable: _s,
        builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(24, 18, 24, 24), children: [
          Text('YOU ARE IN', style: FrText.body(size: 11.5, color: FrColors.plum, weight: FontWeight.w800).copyWith(letterSpacing: 2)),
          const SizedBox(height: 10),
          Text('Welcome,\n${_s.name}.', style: FrText.display(size: 38)),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FrColors.ink, FrColors.plumDeep, FrColors.plum]), boxShadow: [BoxShadow(color: FrColors.plum.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 16))]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(_s.name, size: 62, ring: true),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: FrText.display(size: 23, color: Colors.white)), Text([_s.region, _s.country].where((e) => e.isNotEmpty).join(', ').isEmpty ? 'Fictiva Read member' : [_s.region, _s.country].where((e) => e.isNotEmpty).join(', '), style: FrText.body(size: 12.5, color: Colors.white70))])),
              ]),
              const SizedBox(height: 26),
              Text('MEMBER ID', style: FrText.body(size: 10.5, color: Colors.white60, weight: FontWeight.w800).copyWith(letterSpacing: 2)),
              const SizedBox(height: 2),
              Row(children: [
                Expanded(child: Text(_s.memberId.isEmpty ? '— — —' : _s.memberId.replaceAllMapped(RegExp(r'(\d{3})(?=\d)'), (m) => '${m[1]} '), style: FrText.display(size: 30, color: Colors.white).copyWith(letterSpacing: 1))),
                if (_s.memberId.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _s.memberId));
                      toast(context, 'Member ID copied');
                    },
                    child: const Icon(Icons.copy_rounded, color: Colors.white70, size: 20),
                  ),
              ]),
              const SizedBox(height: 18),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final g in _genres.take(4)) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)), child: Text(g, style: FrText.body(size: 11.5, color: Colors.white, weight: FontWeight.w700)))]),
            ]),
          ).animate().fadeIn(duration: 500.ms).slideY(begin: .08, end: 0, duration: 500.ms, curve: Curves.easeOut).shimmer(delay: 500.ms, duration: 1200.ms, color: Colors.white24),
          const SizedBox(height: 16),
          FrCard(
            child: Row(children: [
              Container(width: 46, height: 46, decoration: const BoxDecoration(color: Color(0xFFF2C46A), shape: BoxShape.circle), child: const ZubaIcon(color: FrColors.ink)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${_s.coins} ZUBA are yours', style: FrText.body(size: 15, color: FrColors.ink, weight: FontWeight.w800)), Text('Check in every day to earn more and keep your streak alive.', style: FrText.body(size: 12.5))])),
            ]),
          ).animate().fadeIn(delay: 250.ms, duration: 500.ms),
        ]),
      );
}
