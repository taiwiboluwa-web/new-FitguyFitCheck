import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_constants.dart';

abstract final class AppTheme {
  static ThemeData get light {
    const ink = AppConstants.primaryText;
    const plum = AppConstants.primary;
    const line = Color(0xFFEAE3DC);
    final scheme = ColorScheme.fromSeed(
      seedColor: plum,
      brightness: Brightness.light,
      primary: plum,
      secondary: AppConstants.gold,
      surface: AppConstants.surface,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppConstants.background,
      textTheme: GoogleFonts.manropeTextTheme().apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppConstants.background,
        foregroundColor: ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppConstants.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppConstants.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
        hintStyle: const TextStyle(color: AppConstants.muted, fontSize: 13),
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
          borderSide: const BorderSide(color: plum, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppConstants.surface,
        indicatorColor: AppConstants.blush,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
          TextStyle(fontSize: 10, fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500, color: ink)),
      ),
      dividerColor: line,
    );
  }
}
