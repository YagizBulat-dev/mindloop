import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTheme {
  static const paper = Color(0xFFF7F0E3);
  static const paperDark = Color(0xFFECE0CC);
  static const ink = Color(0xFF29251F);
  static const mutedInk = Color(0xFF746B5E);
  static const terracotta = Color(0xFFB85C3B);
  static const sage = Color(0xFF71816D);
  static const darkPaper = Color(0xFF1F1C18);
  static const darkSurface = Color(0xFF2A2621);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: terracotta,
      brightness: Brightness.light,
      surface: paper,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paper,
    );
    final inter = GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(bodyColor: ink, displayColor: ink);

    return base.copyWith(
      textTheme: inter.copyWith(
        displayLarge: GoogleFonts.lora(textStyle: inter.displayLarge),
        displayMedium: GoogleFonts.lora(textStyle: inter.displayMedium),
        headlineLarge: GoogleFonts.lora(textStyle: inter.headlineLarge),
        headlineMedium: GoogleFonts.lora(textStyle: inter.headlineMedium),
        titleLarge: GoogleFonts.lora(
          textStyle: inter.titleLarge,
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.72),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: paperDark),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.62),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: paperDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: paperDark),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: terracotta,
        foregroundColor: Colors.white,
      ),
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: terracotta,
      brightness: Brightness.dark,
      surface: darkSurface,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkPaper,
    );
    final inter = GoogleFonts.interTextTheme(base.textTheme);

    return base.copyWith(
      textTheme: inter.copyWith(
        displayLarge: GoogleFonts.lora(textStyle: inter.displayLarge),
        displayMedium: GoogleFonts.lora(textStyle: inter.displayMedium),
        headlineLarge: GoogleFonts.lora(textStyle: inter.headlineLarge),
        headlineMedium: GoogleFonts.lora(textStyle: inter.headlineMedium),
        titleLarge: GoogleFonts.lora(
          textStyle: inter.titleLarge,
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkPaper,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: .08)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: .06),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: .12)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: terracotta,
        foregroundColor: Colors.white,
      ),
    );
  }
}
