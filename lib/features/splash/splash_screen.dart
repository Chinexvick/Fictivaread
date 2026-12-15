import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../home/home_screen.dart';
import '../../state/app_state.dart';
import '../auth/setup_flow.dart';
import '../../core/guidelines_dialog.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2300), () async {
      if (!mounted) return;
      // Right after the welcome screen: everyone agrees to the community guidelines once.
      if (!AppState.I.guidelinesLocal) {
        await showGuidelinesAgree(context, author: false);
        if (!mounted) return;
      }
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => !AppState.I.guest && !AppState.I.onboarded ? const SetupFlow() : (AppState.I.introSeen ? const HomeScreen() : const ChooseTypeScreen()),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(children: [
        Center(child: Opacity(opacity: .07, child: Transform.rotate(angle: -.12, child: Image.asset('assets/logo/full_wine.png', width: 460))).animate().fadeIn(duration: 800.ms).scale(begin: const Offset(.9, .9), duration: 1400.ms, curve: Curves.easeOut)),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 90),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Discover', style: FrText.display(size: 50, color: FrColors.orchid).copyWith(fontStyle: FontStyle.italic, height: 1)),
              Text('Great Stories', style: FrText.display(size: 50, color: FrColors.plum).copyWith(fontStyle: FontStyle.italic, height: 1.05)),
              const SizedBox(height: 6),
              Text('on FictivaRead!', style: FrText.body(size: 20, color: FrColors.orchid, weight: FontWeight.w700)),
            ]),
          ).animate().fadeIn(delay: 500.ms, duration: 600.ms).slideY(begin: .12, end: 0, delay: 500.ms, duration: 600.ms, curve: Curves.easeOutBack).rotate(begin: -.02, end: -.035, delay: 500.ms),
        ),
        Positioned(left: 0, right: 0, bottom: 50, child: Center(child: Image.asset('assets/logo/full_wine.png', width: 150)).animate().fadeIn(duration: 500.ms)),
      ]),
    );
  }
}

/// First launch: "Choose a type", like the reference app, then straight in as a visitor.
class ChooseTypeScreen extends StatelessWidget {
  const ChooseTypeScreen({super.key});

  void _pick(BuildContext context, List<String> genres) {
    AppState.I.finishIntro(genres);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    Widget card(String label, String sub, String img, List<Color> colors, List<String> genres) => GestureDetector(
          onTap: () => _pick(context, genres),
          child: Container(
            height: 128,
            margin: const EdgeInsets.only(bottom: 18),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: colors), boxShadow: [BoxShadow(color: colors.last.withValues(alpha: .35), blurRadius: 22, offset: const Offset(0, 10))]),
            child: Row(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(label, style: FrText.display(size: 25, color: Colors.white)), const SizedBox(height: 3), Text(sub, style: FrText.body(size: 12.5, color: Colors.white.withValues(alpha: .85)))]),
                ),
              ),
              ClipPath(clipper: _Arc(), child: Image.asset(img, width: 132, height: 128, fit: BoxFit.cover, cacheWidth: 400)),
            ]),
          ),
        );
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, FrColors.blush, FrColors.lavender])),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => _pick(context, const []), child: Row(mainAxisSize: MainAxisSize.min, children: [Text('Skip', style: FrText.body(size: 16, color: FrColors.text)), const Icon(Icons.chevron_right_rounded, color: FrColors.text)]))),
              const Spacer(),
              Text('Choose a type', style: FrText.display(size: 38)),
              const SizedBox(height: 6),
              Text('We will line up stories you are more likely to love. You can change this any time.', style: FrText.body(size: 14)),
              const SizedBox(height: 26),
              card('Female novels', 'Romance, werewolf, billionaire, revenge', 'assets/img/person_18.jpg', const [FrColors.orchid, FrColors.plum], const ['Romance', 'Werewolf', 'Billionaire', 'CEO Romance', 'Revenge', 'Dark Romance']),
              card('Male novels', 'Fantasy, adventure, thriller, mafia', 'assets/img/person_13.jpg', const [Color(0xFF5A6FD8), Color(0xFF2B2F7A)], const ['Fantasy', 'Adventure', 'Thriller', 'Mafia', 'Sci-Fi', 'Mystery']),
              const Spacer(flex: 2),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Arc extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * .38, 0)
    ..quadraticBezierTo(-s.width * .12, s.height * .5, s.width * .38, s.height)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width, 0)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
