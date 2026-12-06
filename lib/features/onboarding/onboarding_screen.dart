import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../core/theme.dart';
import '../../core/widgets/fr_logo.dart';
import '../../core/widgets/pill_button.dart';
import '../auth/login_screen.dart';
import '../home/home_screen.dart';
import 'onboarding_art.dart';

class _Page {
  const _Page(this.title, this.body, this.art);
  final String title;
  final String body;
  final Widget art;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    _Page('Stories That\nKeep You Reading',
        'Dive into romance, werewolf, mafia, fantasy and more. New chapters land every day.', ArtReaders()),
    _Page('Write It.\nShare It. Earn.',
        'Share your chapters, grow your audience and tell the stories only you can tell.', ArtAuthors()),
    _Page('Find Your Next\nObsession',
        'Trending lists, rising stars and picks made for you. Never run out of books.', ArtDiscover()),
    _Page('Your Story\nStarts Here',
        'Join Fictiva Read to build your library, follow authors and publish your own books.', ArtJoin()),
  ];

  bool get _last => _index == _pages.length - 1;

  void _next() {
    _controller.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  void _guest() => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, .55, 1],
            colors: [Colors.white, FrColors.lavender, Color(0xFFFFD6EE)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                child: Row(
                  children: [
                    const FrLogo(size: 22),
                    const Spacer(),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _last ? 0 : 1,
                      child: TextButton(
                        onPressed: _last ? null : () => _controller.animateToPage(_pages.length - 1,
                            duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic),
                        child: Text('Skip', style: FrText.body(size: 14, color: FrColors.muted, weight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _PageView(page: _pages[i]),
                ),
              ),
              SmoothPageIndicator(
                controller: _controller,
                count: _pages.length,
                effect: ExpandingDotsEffect(
                  dotHeight: 7,
                  dotWidth: 7,
                  expansionFactor: 3.2,
                  activeDotColor: FrColors.plum,
                  dotColor: FrColors.plum.withValues(alpha: 0.2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _last
                      ? AuthButtons(key: const ValueKey('auth'), onGuest: _guest)
                      : Column(
                          key: const ValueKey('next'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PillButton(label: 'Continue', onPressed: _next),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageView extends StatelessWidget {
  const _PageView({required this.page});
  final _Page page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: page.art)
                  .animate(key: ValueKey(page.title))
                  .fadeIn(duration: 500.ms)
                  .slideY(begin: .05, end: 0, duration: 500.ms, curve: Curves.easeOut),
            ),
          ),
          Text(page.title, textAlign: TextAlign.center, style: FrText.display(size: 36)),
          const SizedBox(height: 12),
          Text(page.body, textAlign: TextAlign.center, style: FrText.body(size: 14.5)),
          const SizedBox(height: 22),
        ],
      ),
    );
  }
}
