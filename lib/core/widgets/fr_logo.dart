import 'package:flutter/material.dart';
import '../theme.dart';

/// Compact brand lockup: the F-pen symbol + "Fictiva Read" text.
/// Use on light backgrounds. [color] tints the text only.
class FrLogo extends StatelessWidget {
  const FrLogo({super.key, this.size = 28, this.color = FrColors.ink, this.wordmark = true});

  final double size;
  final Color color;
  final bool wordmark;

  @override
  Widget build(BuildContext context) => Image.asset(color.computeLuminance() > .6 ? 'assets/logo/full_white.png' : 'assets/logo/full_wine.png', height: size * 2.3, filterQuality: FilterQuality.high);
}

class FrFullLogo extends StatelessWidget {
  const FrFullLogo({super.key, this.width = 300});
  final double width;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/logo/full_logo.png', width: width, filterQuality: FilterQuality.high);
}
