import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color primaryCharcoal = Color(0xFF0F172A); // #0F172A
  static const Color brandOrange = Color(0xFFE67E22);     // #E67E22
  static const Color brandAmber = Color(0xFFF59E0B);      // #F59E0B
  static const Color brandTeal = Color(0xFF0D9488);       // #0D9488 (Teal used in Telehealth and success)
  static const Color borderGray = Color(0xFFE2E8F0);      // #E2E8F0
  static const Color bgBase = Color(0xFFF8FAFC);          // #F8FAFC
  static const Color bgPeach = Color(0xFFFFF5F1);         // Soft off-white / peach tint

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bgBase,
      primaryColor: primaryCharcoal,
      colorScheme: const ColorScheme.light(
        primary: primaryCharcoal,
        secondary: brandOrange,
        tertiary: brandTeal,
        surface: Colors.white,
        error: Colors.redAccent,
      ),
      dividerTheme: const DividerThemeData(
        color: borderGray,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: borderGray, width: 1),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: borderGray),
        ),
      ),
      textTheme: TextTheme(
        // Modern headings: Outfit or Space Grotesk
        displayLarge: GoogleFonts.outfit(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: primaryCharcoal,
        ),
        titleLarge: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: primaryCharcoal,
        ),
        titleMedium: GoogleFonts.outfit(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: primaryCharcoal,
        ),
        titleSmall: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: primaryCharcoal,
        ),
        // Secondary/Body texts: Inter
        bodyLarge: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: primaryCharcoal,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 12,
          color: Colors.grey.shade600,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 10,
          color: Colors.grey.shade400,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: primaryCharcoal,
        ),
      ),
    );
  }

  // Telemetry, metrics, and distance records font style: JetBrains Mono
  static TextStyle monoStyle({
    double fontSize = 11,
    Color? color,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      color: color ?? primaryCharcoal,
      fontWeight: fontWeight,
    );
  }

  static TextStyle headingStyle({
    double fontSize = 18,
    Color? color,
    FontWeight fontWeight = FontWeight.bold,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      color: color ?? primaryCharcoal,
      fontWeight: fontWeight,
    );
  }

  static TextStyle bodyStyle({
    double fontSize = 12,
    Color? color,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      color: color ?? Colors.grey.shade600,
      fontWeight: fontWeight,
    );
  }
}
