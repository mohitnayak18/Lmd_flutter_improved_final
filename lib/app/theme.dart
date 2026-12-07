import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Brand colours of the LMD app design (red and black, Lato).
/// Older names (berry, berryStrong, tint …) are kept so every screen uses the new colours.
class C {
  static const red = Color(0xFFD7263D);         // primary: buttons, accents, hero
  static const redLive = Color(0xFFE0303B);     // "Live deal" tag
  static const redTint = Color(0xFFFDECEE);
  static const navy = Color(0xFF14151A);        // the design's "navy" is black
  static const navy2 = Color(0xFF2A2C33);
  static const hot = Color(0xFFE8609E);         // saved heart

  static const berry = red;
  static const berryStrong = red;
  static const tint = redTint;
  static const line = Color(0xFFF3C4CA);
  static const ink = Color(0xFF0F1222);
  static const ink2 = Color(0xFF3B3F52);
  static const meta = Color(0xFF6B6F80);
  static const border = Color(0xFFE7E8EE);
  static const soft = Color(0xFFF4F5F8);
  static const green = Color(0xFF17803F);
  static const greenTint = Color(0xFFE9F7EF);
  static const mint = Color(0xFFE9F7EF);
  static const mintLine = Color(0xFFCFEEDD);
  static const amber = Color(0xFFA86A00);
  static const sand = Color(0xFFFFF7D9);
  static const blue = Color(0xFF1D6FB8);
  static const blueTint = Color(0xFFE8F3FD);
  static const violet = Color(0xFF6B46C1);
  static const violetTint = Color(0xFFF1ECFD);
  static const orange = Color(0xFFE2640F);
  static const orangeTint = Color(0xFFFFF1E6);
  static const teal = Color(0xFF0F8285);
  static const tealTint = Color(0xFFE5F6F6);
  static const star = Color(0xFFE8890C);
  static const footer = soft;
}

/// The design has flat colours; these keep the old gradient names working.
class G {
  static const button = LinearGradient(colors: [C.red, C.red]);
  static const blush = LinearGradient(colors: [C.red, C.red]);
  static const gloss = LinearGradient(colors: [Color(0x00FFFFFF), Color(0x00FFFFFF)]);
  static const mint = LinearGradient(colors: [C.soft, C.soft]);
  static const sand = LinearGradient(colors: [C.sand, C.sand]);
}

/// Colour pairs (background, icon) used by tiles and chips.
const palette = [
  (Color(0xFFFDECEE), C.red), (C.greenTint, C.green), (C.orangeTint, C.orange), (C.blueTint, C.blue),
  (C.violetTint, C.violet), (C.sand, C.amber), (C.tealTint, C.teal),
];

TextStyle lato({double size = 15, FontWeight weight = FontWeight.w400, Color color = C.ink, double? height, FontStyle? style, double? spacing}) =>
    GoogleFonts.lato(fontSize: size, fontWeight: weight, color: color, height: height, fontStyle: style, letterSpacing: spacing);

/// Big headings: Lato black. The accent part of a heading is red (design: <em>).
TextStyle display(double size, {Color color = C.ink}) => lato(size: size, weight: FontWeight.w900, color: color, height: 1.15, spacing: -0.3);
TextStyle serif(double size, {Color color = C.red}) => lato(size: size, weight: FontWeight.w900, color: color == C.ink ? C.red : color, height: 1.15, spacing: -0.3);
TextStyle h2([double size = 20]) => lato(size: size, weight: FontWeight.w900, height: 1.15, spacing: -0.2);
TextStyle metaStyle([double size = 13]) => lato(size: size, color: C.meta, height: 1.35);

ThemeData appTheme() {
  final base = ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: C.red, primary: C.red, surface: Colors.white), scaffoldBackgroundColor: Colors.white);
  return base.copyWith(
    textTheme: GoogleFonts.latoTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink),
    appBarTheme: AppBarTheme(backgroundColor: Colors.white, foregroundColor: C.ink, elevation: 0, scrolledUnderElevation: 0.5, centerTitle: false, titleTextStyle: lato(size: 16, weight: FontWeight.w900)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: lato(size: 15, color: const Color(0xFF8A8D9B)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.border, width: 1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.border, width: 1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.red, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.red)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.ink, contentTextStyle: lato(size: 14, color: Colors.white), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    dividerColor: C.border,
    radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.red : C.meta)),
    checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.red : null)),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.red),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: C.red, textStyle: lato(size: 14, weight: FontWeight.w800))),
  );
}
