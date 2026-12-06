import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fictiva Read design tokens.
class FrColors {
  static const plum = Color(0xFF7A1238); // brand burgundy
  static const plumDeep = Color(0xFF45081E);
  static const orchid = Color(0xFFD23B74); // rose accent
  static const blush = Color(0xFFFCE7EE);
  static const lavender = Color(0xFFF9DCE6);
  static const ink = Color(0xFF5E0B2B); // buttons and headings
  static const text = Color(0xFF2B0E19);
  static const muted = Color(0xFF8B6A76);
  static const line = Color(0xFFF2D5DF);
  static const paper = Color(0xFFFEF4F7);
  static const chip = Color(0xFFF9E3EA);
  static const gold = Color(0xFFF2C46A);
  static const white = Colors.white;
}

class FrText {
  /// Big condensed-feeling display headline (onboarding titles).
  static TextStyle display({double size = 34, Color color = FrColors.ink}) =>
      GoogleFonts.playfairDisplay(fontSize: size, height: 1.08, letterSpacing: -0.3, fontWeight: FontWeight.w700, color: color);

  static TextStyle body({double size = 14, Color color = FrColors.muted, FontWeight weight = FontWeight.w500, double height = 1.45}) =>
      GoogleFonts.poppins(fontSize: size * .96, height: height, fontWeight: weight, color: color);

  /// Serif used on generated book covers.
  static TextStyle cover({double size = 14, Color color = Colors.white}) =>
      GoogleFonts.playfairDisplay(
        fontSize: size,
        height: 1.05,
        fontWeight: FontWeight.w800,
        color: color,
      );
}

ThemeData buildFrTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: FrColors.plum,
      primary: FrColors.plum,
      secondary: FrColors.orchid,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: FrColors.paper,
  );
  OutlineInputBorder ob(Color c, [double w = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(backgroundColor: FrColors.paper, foregroundColor: FrColors.ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false, titleTextStyle: FrText.display(size: 24)),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: FrColors.paper, surfaceTintColor: Colors.transparent, showDragHandle: true, dragHandleColor: Color(0xFFD9D0DE), shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32)))),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), titleTextStyle: FrText.display(size: 22), contentTextStyle: FrText.body(size: 14, color: FrColors.ink)),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: FrColors.ink, contentTextStyle: FrText.body(size: 13.5, color: Colors.white, weight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: FrColors.ink, textStyle: FrText.body(size: 13.5, weight: FontWeight.w800))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: FrColors.ink, foregroundColor: Colors.white, shape: const StadiumBorder(), textStyle: FrText.body(size: 14, weight: FontWeight.w800))),
    sliderTheme: const SliderThemeData(activeTrackColor: FrColors.ink, thumbColor: FrColors.ink, inactiveTrackColor: FrColors.line, trackHeight: 4),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: FrColors.ink),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: FrColors.ink, selectionHandleColor: FrColors.ink, selectionColor: Color(0x33B649C9)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      hintStyle: FrText.body(size: 14.5, color: const Color(0xFFA79FAC)),
      labelStyle: FrText.body(size: 14.5),
      floatingLabelStyle: FrText.body(size: 14, color: FrColors.ink, weight: FontWeight.w700),
      prefixIconColor: FrColors.ink,
      border: ob(FrColors.line),
      enabledBorder: ob(FrColors.line),
      focusedBorder: ob(FrColors.ink, 1.6),
      errorBorder: ob(const Color(0xFFD7263D)),
      focusedErrorBorder: ob(const Color(0xFFD7263D), 1.6),
    ),
  );
}
