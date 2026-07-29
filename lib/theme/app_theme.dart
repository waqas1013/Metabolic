import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Style Option 2 Faded: Muted Dusty Sunset Coral & Soft Lavender (Elegant Soft Dark Theme)
class AppTheme {
  // Color constants - Style 2 Faded: Soft Dusty Coral & Lavender
  static const Color background = Color(0xFF0F0C18);
  static const Color surface = Color(0xFF1A1626);
  static const Color surfaceLight = Color(0xFF262035);
  static const Color primary = Color(0xFFEF7965); // Soft Dusty Sunset Coral
  static const Color secondary = Color(0xFFA87CCB); // Soft Lavender Violet
  static const Color accent = Color(0xFFF4B258); // Soft Warm Peach Amber
  static const Color error = Color(0xFFE85F75); // Soft Rose Crimson
  static const Color success = Color(0xFF4EBA8F); // Soft Mint Green
  static const Color warning = Color(0xFFF4B258); // Soft Warm Amber
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFF9EA3B5); // Muted Slate Grey
  static const Color textMuted = Color(0xFF6E7385);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, Color(0xFFD9557C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [secondary, Color(0xFF5B8DEF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1E192D), Color(0xFF141020)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static BoxDecoration get glassmorphismDecoration => BoxDecoration(
        color: surface.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      );

  static BoxDecoration get glassmorphismDecorationSubtle => BoxDecoration(
        color: surfaceLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
      );

  static ThemeData get darkTheme {
    final textTheme = GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: error,
      ),
      textTheme: textTheme.copyWith(
        headlineLarge: textTheme.headlineLarge?.copyWith(
          color: textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          color: textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          color: textPrimary,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: textTheme.bodyLarge?.copyWith(color: textPrimary),
        bodyMedium: textTheme.bodyMedium?.copyWith(color: textSecondary),
        bodySmall: textTheme.bodySmall?.copyWith(color: textMuted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          letterSpacing: -0.3,
        ),
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF141020),
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 12,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: TextStyle(fontSize: 12),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceLight,
        contentTextStyle: GoogleFonts.outfit(color: textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceLight.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }

  /// Returns a color based on a normalized score [0..1].
  /// If inverted (for back comfort), low = green, high = red.
  static Color scoreColor(double normalized, {bool invert = false}) {
    final t = invert ? normalized : 1.0 - normalized;
    if (t < 0.5) {
      return Color.lerp(success, warning, t * 2)!;
    }
    return Color.lerp(warning, error, (t - 0.5) * 2)!;
  }
}
