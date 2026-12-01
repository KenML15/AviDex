import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color pokedexRed = Color(0xFFD32F2F);
  static const Color pokedexDarkRed = Color(0xFF8E0000);
  static const Color forestGreen = Color(0xFF1B5E20);
  static const Color emeraldAccent = Color(0xFF00BFA5);
  static const Color darkSlate = Color(0xFF161D22);

  // Paleta Clara
  static const Color backgroundLight = Color(0xFFF2F5F3);
  static const Color cardLight = Colors.white;

  // Paleta Oscura de Campo (Bajo deslumbramiento)
  static const Color backgroundDark = Color(0xFF0B0F12);
  static const Color cardDark = Color(0xFF151C21);
  static const Color surfaceElevatedDark = Color(0xFF1E272E);

  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  static void alternarTema() {
    themeModeNotifier.value = themeModeNotifier.value == ThemeMode.light
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color cardColor(BuildContext context) =>
      isDark(context) ? cardDark : cardLight;

  static Color elevatedColor(BuildContext context) =>
      isDark(context) ? surfaceElevatedDark : const Color(0xFFE8ECE9);

  static Color primaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFFECEFF1) : darkSlate;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? const Color(0xFF90A4AE) : Colors.grey.shade600;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: forestGreen,
        primary: forestGreen,
        secondary: pokedexRed,
        surface: backgroundLight,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: backgroundLight,
      cardColor: cardLight,
      dividerColor: Colors.grey.shade200,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: pokedexRed,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: emeraldAccent,
        primary: emeraldAccent,
        secondary: pokedexRed,
        surface: cardDark,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: backgroundDark,
      cardColor: cardDark,
      dividerColor: Colors.white10,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme,
      ).apply(
        bodyColor: const Color(0xFFECEFF1),
        displayColor: const Color(0xFFECEFF1),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevatedDark,
        hintStyle: const TextStyle(color: Color(0xFF78909C)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white12),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF151C21),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}