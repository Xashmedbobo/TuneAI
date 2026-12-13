import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// TuneAI design system — light & dark. Call [applyBrightness] when theme mode changes.
class TuneAITheme {
  static Brightness _brightness = Brightness.light;

  static void applyBrightness(Brightness brightness) {
    _brightness = brightness;
  }

  static bool get isDark => _brightness == Brightness.dark;

  static const Color primary = Color(0xFF0066FF);
  static const Color primaryDark = Color(0xFF0052CC);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color creditGold = Color(0xFFF59E0B);

  static Color get primarySoft =>
      isDark ? const Color(0xFF132A4D) : const Color(0xFFE8F0FF);
  static Color get background =>
      isDark ? const Color(0xFF0B1220) : const Color(0xFFF5F7FB);
  static Color get surface =>
      isDark ? const Color(0xFF151E2E) : const Color(0xFFFFFFFF);
  static Color get surfaceMuted =>
      isDark ? const Color(0xFF1C2738) : const Color(0xFFF0F3F8);
  static Color get border =>
      isDark ? const Color(0xFF2A364A) : const Color(0xFFE6EAF0);
  static Color get textPrimary =>
      isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827);
  static Color get textSecondary =>
      isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  static Color get textTertiary =>
      isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);

  // Legacy aliases
  static Color get darkBackground => background;
  static Color get surfaceDark => surface;
  static Color get surfaceElevated => surfaceMuted;
  static const Color accentCyan = primary;
  static const Color accentAmber = creditGold;

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: (isDark ? Colors.black : const Color(0xFF111827)).withValues(alpha: isDark ? 0.35 : 0.06),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.18),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static ThemeData get lightTheme => _build(Brightness.light);

  static ThemeData get darkTheme => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF0B1220) : const Color(0xFFF5F7FB);
    final surf = dark ? const Color(0xFF151E2E) : const Color(0xFFFFFFFF);
    final muted = dark ? const Color(0xFF1C2738) : const Color(0xFFF0F3F8);
    final brd = dark ? const Color(0xFF2A364A) : const Color(0xFFE6EAF0);
    final text = dark ? const Color(0xFFF3F4F6) : const Color(0xFF111827);
    final textSec = dark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final textTer = dark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF);
    final soft = dark ? const Color(0xFF132A4D) : const Color(0xFFE8F0FF);

    final baseText = GoogleFonts.outfitTextTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: Colors.white,
        secondary: primaryDark,
        onSecondary: Colors.white,
        surface: surf,
        onSurface: text,
        error: danger,
        onError: Colors.white,
      ),
      textTheme: baseText.apply(bodyColor: text, displayColor: text),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: text),
        titleTextStyle: GoogleFonts.outfit(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surf,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: brd),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: primary.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: brd, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surf,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: brd),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: brd),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        hintStyle: GoogleFonts.outfit(color: textTer, fontSize: 15),
        labelStyle: GoogleFonts.outfit(color: textSec),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: muted,
        selectedColor: soft,
        labelStyle: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surf,
        selectedItemColor: primary,
        unselectedItemColor: textTer,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerColor: brd,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: text,
        contentTextStyle: GoogleFonts.outfit(color: dark ? bg : Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surf,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.outfit(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : const Color(0xFFD1D5DB),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
    );
  }
}
