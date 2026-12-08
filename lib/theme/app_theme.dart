import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Saved color palette definition so any curated theme can be recalled or swapped easily.
class ThemePalettePreset {
  final String name;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceLight;
  final Color border;
  final Color primary;
  final Color primaryDark;
  final Color secondary;
  final Color accent;
  final Color success;
  final Color warning;
  final Color error;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  const ThemePalettePreset({
    required this.name,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceLight,
    required this.border,
    required this.primary,
    required this.primaryDark,
    required this.secondary,
    required this.accent,
    required this.success,
    required this.warning,
    required this.error,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
  });
}

/// Curated palette archive (all 6 options saved for easy future switching).
class AppThemePresets {
  static const aegeanNavy = ThemePalettePreset(
    name: '1. Deep Aegean Navy',
    brightness: Brightness.dark,
    background: Color(0xFF132038),
    surface: Color(0xFF1D2E4E),
    surfaceLight: Color(0xFF283D66),
    border: Color(0xFF334C7D),
    primary: Color(0xFFFF7A59),
    primaryDark: Color(0xFFE85D42),
    secondary: Color(0xFF38BDF8),
    accent: Color(0xFFF5B74F),
    success: Color(0xFF2DD4BF),
    warning: Color(0xFFF5B74F),
    error: Color(0xFFF4607A),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF9FB2CC),
    textMuted: Color(0xFF7389A8),
  );

  static const sageForestMist = ThemePalettePreset(
    name: '2. Sage Forest Mist',
    brightness: Brightness.light,
    background: Color(0xFFC4D3C8),
    surface: Color(0xFFD7E2DA),
    surfaceLight: Color(0xFFB6C8BC),
    border: Color(0xFFA4B8AA),
    primary: Color(0xFF176B55),
    primaryDark: Color(0xFF125845),
    secondary: Color(0xFFD96643),
    accent: Color(0xFFD9932B),
    success: Color(0xFF1A7F5A),
    warning: Color(0xFFD98A2B),
    error: Color(0xFFD64C5B),
    textPrimary: Color(0xFF15261F),
    textSecondary: Color(0xFF3B5449),
    textMuted: Color(0xFF567064),
  );

  static const warmEspressoGold = ThemePalettePreset(
    name: '3. Warm Espresso & Gold',
    brightness: Brightness.dark,
    background: Color(0xFF211915),
    surface: Color(0xFF30241E),
    surfaceLight: Color(0xFF403129),
    border: Color(0xFF524036),
    primary: Color(0xFFE5A03E),
    primaryDark: Color(0xFFCE8426),
    secondary: Color(0xFFE06D4F),
    accent: Color(0xFFF2B04C),
    success: Color(0xFF5CC689),
    warning: Color(0xFFF2B04C),
    error: Color(0xFFF06575),
    textPrimary: Color(0xFFF5ECE4),
    textSecondary: Color(0xFFC2B0A2),
    textMuted: Color(0xFF937F70),
  );

  static const coolHorizonBlue = ThemePalettePreset(
    name: '4. Cool Horizon Blue',
    brightness: Brightness.light,
    background: Color(0xFFC8D4E3),
    surface: Color(0xFFDCE4EF),
    surfaceLight: Color(0xFFBCCAD9),
    border: Color(0xFFAABBD0),
    primary: Color(0xFF2563EB),
    primaryDark: Color(0xFF1D4ED8),
    secondary: Color(0xFFEA580C),
    accent: Color(0xFFD98A2B),
    success: Color(0xFF0D9488),
    warning: Color(0xFFD98A2B),
    error: Color(0xFFDC2626),
    textPrimary: Color(0xFF0F1C2E),
    textSecondary: Color(0xFF3B4F6B),
    textMuted: Color(0xFF5A708C),
  );

  static const twilightPlumPeach = ThemePalettePreset(
    name: '5. Twilight Plum & Peach',
    brightness: Brightness.dark,
    background: Color(0xFF1F1830),
    surface: Color(0xFF2D2345),
    surfaceLight: Color(0xFF3C305B),
    border: Color(0xFF4E3F73),
    primary: Color(0xFFFF8468),
    primaryDark: Color(0xFFE66450),
    secondary: Color(0xFF9B8AFB),
    accent: Color(0xFFF4B258),
    success: Color(0xFF45D19C),
    warning: Color(0xFFF4B258),
    error: Color(0xFFF06575),
    textPrimary: Color(0xFFF3EFFA),
    textSecondary: Color(0xFFB8AED1),
    textMuted: Color(0xFF8C80AB),
  );

  static const deepPineAmber = ThemePalettePreset(
    name: '6. Deep Pine & Amber',
    brightness: Brightness.dark,
    background: Color(0xFF13241E),
    surface: Color(0xFF1C342B),
    surfaceLight: Color(0xFF27473B),
    border: Color(0xFF345C4D),
    primary: Color(0xFFEAB308),
    primaryDark: Color(0xFFD49708),
    secondary: Color(0xFF34D399),
    accent: Color(0xFFF5B74F),
    success: Color(0xFF34D399),
    warning: Color(0xFFF5B74F),
    error: Color(0xFFF06575),
    textPrimary: Color(0xFFECF5F0),
    textSecondary: Color(0xFFA3C2B4),
    textMuted: Color(0xFF769989),
  );

  static const nordicSlateStudio = ThemePalettePreset(
    name: '7. Nordic Slate Studio',
    brightness: Brightness.dark,
    background: Color(0xFF232B2E),
    surface: Color(0xFF2F393D),
    surfaceLight: Color(0xFF3C484D),
    border: Color(0xFF47555B),
    primary: Color(0xFF22B598),
    primaryDark: Color(0xFF14947B),
    secondary: Color(0xFFF07D5E),
    accent: Color(0xFFF2B04C),
    success: Color(0xFF2CC98F),
    warning: Color(0xFFF2B04C),
    error: Color(0xFFF06575),
    textPrimary: Color(0xFFEEF2F1),
    textSecondary: Color(0xFFB3C1C5),
    textMuted: Color(0xFF819297),
  );

  static const List<ThemePalettePreset> all = [
    aegeanNavy,
    sageForestMist,
    warmEspressoGold,
    coolHorizonBlue,
    twilightPlumPeach,
    deepPineAmber,
    nordicSlateStudio,
  ];
}

/// Active Theme: #7 Nordic Slate Studio (Deep Slate-Sage Grey, Eucalyptus Teal & Terracotta)
class AppTheme {
  static const Color background = Color(0xFF232B2E); // Deep Velvety Slate-Sage Grey
  static const Color surface = Color(0xFF2F393D); // Elevated Charcoal-Slate Cards
  static const Color surfaceLight = Color(0xFF3C484D); // Mid Slate-Steel Inputs & Pills
  static const Color border = Color(0xFF47555B); // Crisp Subtle Slate Hairline

  static const Color primary = Color(0xFF22B598); // Luminous Eucalyptus Teal
  static const Color primaryDark = Color(0xFF14947B); // Deep Vitality Teal
  static const Color secondary = Color(0xFFF07D5E); // Warm Sunrise Terracotta
  static const Color accent = Color(0xFFF2B04C); // Warm Honey Gold
  static const Color error = Color(0xFFF06575); // Soft Coral Rose
  static const Color success = Color(0xFF2CC98F); // Fresh Botanical Mint
  static const Color warning = Color(0xFFF2B04C); // Warm Golden Amber

  static const Color textPrimary = Color(0xFFEEF2F1); // Soft Warm Mist
  static const Color textSecondary = Color(0xFFB3C1C5); // Soft Cool Silver-Sage
  static const Color textMuted = Color(0xFF819297); // Muted Slate Pebble

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF25C2A3), Color(0xFF139279)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFF38A6C), Color(0xFFDC684B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF333E42), Color(0xFF2B3438)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static BoxDecoration get glassmorphismDecoration => BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      );

  static BoxDecoration get glassmorphismDecorationSubtle => BoxDecoration(
        color: surfaceLight.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1),
      );

  static ThemeData get lightTheme {
    final textTheme = GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      colorScheme: const ColorScheme.dark(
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
        systemOverlayStyle: SystemUiOverlayStyle.light,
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
        backgroundColor: surfaceLight,
        contentTextStyle: GoogleFonts.outfit(color: textPrimary, fontWeight: FontWeight.w500),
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
