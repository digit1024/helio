import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HelioColors {
  static const bg = Color(0xFFFBFBFD);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF5F5F7);
  static const border = Color(0xFFECECEF);
  static const text = Color(0xFF1C1C1E);
  static const textSecondary = Color(0xFF6E6E73);
  static const textTertiary = Color(0xFFA0A0A8);

  static const accent = Color(0xFFFF9F0A);
  static const accentDeep = Color(0xFFFF7A00);
  static const positive = Color(0xFF34C759);
  static const info = Color(0xFF0A84FF);
  static const warn = Color(0xFFFFB020);
  static const danger = Color(0xFFFF3B30);
  static const grid = Color(0xFFE5E5EA);
  static const night = Color(0xFFFFF6E6);

  static const solarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, accentDeep],
  );

  static ColorScheme lightScheme() => const ColorScheme.light(
    primary: accent,
    onPrimary: Colors.white,
    surface: surface,
    onSurface: text,
    secondary: info,
    error: danger,
    outline: border,
    surfaceContainerHighest: surfaceMuted,
  );

  static ColorScheme darkScheme() => const ColorScheme.dark(
    primary: accent,
    onPrimary: Colors.black,
    secondary: info,
    error: danger,
  );
}

class HelioText {
  static TextStyle display({
    double size = 48,
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    color: color ?? HelioColors.text,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle ui({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );
}

ThemeData helioTheme({required Brightness brightness}) {
  final isLight = brightness == Brightness.light;
  final scheme = isLight ? HelioColors.lightScheme() : HelioColors.darkScheme();
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: isLight ? HelioColors.bg : const Color(0xFF0E1116),
  );
  final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: isLight ? HelioColors.text : Colors.white,
    displayColor: isLight ? HelioColors.text : Colors.white,
  );
  return base.copyWith(
    textTheme: textTheme,
    cardTheme: CardThemeData(
      color: isLight ? HelioColors.surface : const Color(0xFF161C24),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isLight ? HelioColors.border : const Color(0xFF243040),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: HelioColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: HelioText.ui(size: 16, weight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isLight ? HelioColors.surfaceMuted : const Color(0xFF1B2430),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isLight
          ? HelioColors.surface.withValues(alpha: 0.9)
          : const Color(0xFF161C24),
      indicatorColor: HelioColors.accent.withValues(alpha: 0.15),
      labelTextStyle: WidgetStatePropertyAll(
        HelioText.ui(size: 12, weight: FontWeight.w600),
      ),
    ),
  );
}
