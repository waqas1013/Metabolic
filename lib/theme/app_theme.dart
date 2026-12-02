import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Morning Studio Theme: Warm Alabaster Linen, Botanical Eucalyptus Teal & Sunrise Terracotta
class AppTheme {
  // Warm, soothing, eye-friendly wellness palette
  static const Color background = Color(0xFFF4F1EA); // Warm Alabaster Linen
  static const Color surface = Color(0xFFFFFFFF); // Crisp Elevated Card White
  static const Color surfaceLight = Color(0xFFECE8DF); // Soft Warm Sand
  static const Color border = Color(0xFFE3DDD2); // Warm Stone Hairline

  static const Color primary = Color(0xFF0E8A72); // Botanical Eucalyptus Teal
  static const Color primaryDark = Color(0xFF0A6E5B); // Deep Vitality Teal
  static const Color secondary = Color(0xFFE06D4F); // Warm Sunrise Terracotta
  static const Color accent = Color(0xFFD9932B); // Warm Honey Amber
  static const Color error = Color(0xFFD64C5B); // Soft Rose Crimson
  static const Color success = Color(0xFF169C6F); // Fresh Botanical Green
  static const Color warning = Color(0xFFD98A2B); // Warm Golden Amber

  static const Color textPrimary = Color(0xFF1B2420); // Deep Forest Charcoal
  static const Color textSecondary = Color(0xFF56655F); // Muted Slate Sage
  static const Color textMuted = Color(0xFF8A9691); // Warm Pebble

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF139B80), Color(0xFF0B7A68)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFE87B5E), Color(0xFFD95F43)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFAF8F4)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static BoxDecoration get glassmorphismDecoration => BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: textPrimary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      );

  static BoxDecoration get glassmorphismDecorationSubtle => BoxDecoration(
        color: surfaceLight.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1),
      );

  static ThemeData get lightTheme {
    final textTheme = GoogleFonts.outfitTextTheme(ThemeData.light().textTheme);
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: const ColorScheme.light(
        primary: primary,
        onPrimary: Colors.white,
        secondary: secondary,
        onSecondary: Colors.white,
        surface: surface,
        onSurface: textPrimary,
        error: error,
        onError: Colors.white,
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
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          letterSpacing: -0.3,
        ),
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary,
        contentTextStyle: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceLight.withValues(alpha: 0.65),
        hintStyle: const TextStyle(color: textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
      ),
    );
  }

  // Alias kept for backwards compatibility
  static ThemeData get darkTheme => lightTheme;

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
