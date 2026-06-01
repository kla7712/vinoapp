import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Paleta ──────────────────────────────────────────────────────────────
  static const Color burgundy      = Color(0xFF6B1B2E);
  static const Color burgundyDark  = Color(0xFF3D0A16);
  static const Color burgundyLight = Color(0xFF8B2A41);
  static const Color gold          = Color(0xFFAF8C2A);
  static const Color goldLight     = Color(0xFFCEAB56);
  static const Color goldSubtle    = Color(0xFFEDD99A);

  // Fondos
  static const Color parchment     = Color(0xFFF6F1E8);
  static const Color parchmentDeep = Color(0xFFEDE5D4);
  static const Color surface       = Color(0xFFFFFFFF);

  // Texto
  static const Color ink           = Color(0xFF160A0E);
  static const Color textDark      = Color(0xFF1E0D13);
  static const Color textMedium    = Color(0xFF6B4050);
  static const Color textLight     = Color(0xFF9E7888);

  // Mantener aliases legacy para no romper código existente
  static const Color cream         = parchment;
  static const Color creamDark     = parchmentDeep;
  static const Color rosado        = Color(0xFFE8A0A0);
  static const Color blanco        = Color(0xFFF5E6A3);
  static const Color espumoso      = Color(0xFFB8D4E8);

  // ── Tipografía ──────────────────────────────────────────────────────────
  static TextStyle playfair({
    double size = 16,
    FontWeight weight = FontWeight.w600,
    Color color = textDark,
    double letterSpacing = 0.2,
    FontStyle style = FontStyle.normal,
  }) =>
      GoogleFonts.playfairDisplay(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        fontStyle: style,
      );

  static TextStyle cormorant({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = textMedium,
    FontStyle style = FontStyle.italic,
  }) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontStyle: style,
      );

  static TextStyle sans({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = textMedium,
    double letterSpacing = 0.1,
  }) =>
      GoogleFonts.jost(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );

  // ── Tema ────────────────────────────────────────────────────────────────
  static ThemeData get theme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: burgundy,
        primary: burgundy,
        secondary: gold,
        surface: parchment,
        onPrimary: Colors.white,
        onSecondary: textDark,
        onSurface: textDark,
      ),
      scaffoldBackgroundColor: parchment,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: burgundyDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: GoogleFonts.playfairDisplay(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 1.0,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: burgundy,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 15),
          textStyle: GoogleFonts.jost(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: burgundy,
          side: const BorderSide(color: burgundy, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
          textStyle: GoogleFonts.jost(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: gold,
          textStyle: GoogleFonts.jost(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: parchmentDeep, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: parchmentDeep, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
        labelStyle: GoogleFonts.jost(color: textMedium, fontSize: 13),
        hintStyle: GoogleFonts.jost(color: textLight, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: parchmentDeep,
        selectedColor: burgundy,
        labelStyle: GoogleFonts.jost(color: textDark, fontSize: 13),
        secondaryLabelStyle: GoogleFonts.jost(color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide.none,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      dividerTheme: const DividerThemeData(
        color: parchmentDeep,
        thickness: 1,
        space: 1,
      ),
      textTheme: GoogleFonts.jostTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.playfairDisplay(
          color: textDark,
          fontWeight: FontWeight.bold,
        ),
        headlineLarge: GoogleFonts.playfairDisplay(
          color: textDark,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: GoogleFonts.playfairDisplay(
          color: textDark,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: GoogleFonts.playfairDisplay(
          color: textDark,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
        titleMedium: GoogleFonts.jost(
          color: textDark,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        bodyMedium: GoogleFonts.jost(color: textMedium, fontSize: 14),
        bodySmall: GoogleFonts.jost(color: textLight, fontSize: 12),
        labelSmall: GoogleFonts.jost(
          color: textLight,
          fontSize: 11,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
