import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_constants.dart';

abstract final class AppTheme {
  static ThemeData get light {
    const ink = AppConstants.primaryText;
    const plum = AppConstants.primary;
    const gold = AppConstants.gold;
    const surface = AppConstants.surface;
    const elevated = AppConstants.elevatedSurface;
    const line = AppConstants.border;

    final scheme = ColorScheme.fromSeed(
      seedColor: plum,
      brightness: Brightness.dark,
      primary: gold,
      onPrimary: const Color(0xFF21162B),
      secondary: gold,
      onSecondary: const Color(0xFF21162B),
      surface: surface,
      onSurface: ink,
      error: const Color(0xFFFF8D93),
      onError: const Color(0xFF2A1017),
    );

    final baseText = GoogleFonts.manropeTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppConstants.background,
      canvasColor: AppConstants.background,
      textTheme: baseText.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppConstants.background,
        foregroundColor: ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
        hintStyle: const TextStyle(color: AppConstants.muted, fontSize: 13),
        labelStyle: const TextStyle(color: AppConstants.muted, fontSize: 13),
        floatingLabelStyle: const TextStyle(color: gold, fontWeight: FontWeight.w700),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: const Color(0xFF21162B),
          disabledBackgroundColor: gold.withValues(alpha: .35),
          disabledForegroundColor: const Color(0xFF21162B).withValues(alpha: .6),
          minimumSize: const Size(double.infinity, 56),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: const Color(0xFF21162B),
          disabledBackgroundColor: gold.withValues(alpha: .35),
          disabledForegroundColor: const Color(0xFF21162B).withValues(alpha: .6),
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: line),
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: gold,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: elevated,
        selectedColor: plum,
        disabledColor: elevated.withValues(alpha: .5),
        secondarySelectedColor: plum,
        labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
        secondaryLabelStyle: const TextStyle(color: ink),
        side: const BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: const Color(0xFF493258),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 10,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? gold : AppConstants.muted,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? gold : AppConstants.muted,
        )),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: gold,
        foregroundColor: Color(0xFF21162B),
        elevation: 5,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: gold),
      dividerColor: line,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevated,
        contentTextStyle: const TextStyle(color: ink),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w900),
        contentTextStyle: const TextStyle(color: AppConstants.muted, height: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: line)),
      ),
    );
  }
}
