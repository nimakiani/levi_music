import 'package:flutter/material.dart';

class AuroraColors {
  static const background = Color(0xFF090A0E);
  static const backgroundAlt = Color(0xFF12141B);
  static const surface = Color(0xFF191C25);
  static const accent = Color(0xFFFF4D6D);
  static const accent2 = Color(0xFFA78BFA);
  static const textSecondary = Color(0xFFA1A1AA);
  static const glassBorder = Color(0x1FFFFFFF); // rgba(255,255,255,0.12)
  static const sheetTint = Color(0xD012141B);
}

const accentChoices = <Color>[
  Color(0xFFFF4D6D),
  Color(0xFFA78BFA),
  Color(0xFF38BDF8),
  Color(0xFF34D399),
  Color(0xFFFBBF24),
  Color(0xFFFB7185),
];

ThemeData buildTheme({required Color accent, required bool amoled}) {
  final bg = amoled ? Colors.black : AuroraColors.background;
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark).copyWith(
    primary: accent,
    secondary: AuroraColors.accent2,
    surface: AuroraColors.surface,
    onSurface: Colors.white,
  );
  final base = ThemeData(
      useMaterial3: true, brightness: Brightness.dark, colorScheme: scheme, scaffoldBackgroundColor: bg);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: .2)),
    sliderTheme: const SliderThemeData(
      trackHeight: 4,
      activeTrackColor: Colors.white,
      inactiveTrackColor: Color(0x33FFFFFF),
      thumbColor: Colors.white,
      overlayColor: Color(0x22FFFFFF),
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AuroraColors.surface,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerColor: AuroraColors.glassBorder,
  );
}
