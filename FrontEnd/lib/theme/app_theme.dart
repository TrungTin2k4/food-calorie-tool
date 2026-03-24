import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        surface: AppColors.background,
        primary: AppColors.primary,
        onPrimary: AppColors.white,
      ),
      textTheme: GoogleFonts.interTextTheme().apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
    );
  }

  // Common BoxDecorations for Neumorphism

  // Used for most cards
  static BoxDecoration neumorphicCard = BoxDecoration(
    color: AppColors.cardColor,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
    boxShadow: const [
      BoxShadow(
        color: AppColors.shadowDarkLighter,
        offset: Offset(8, 8),
        blurRadius: 16,
      ),
      BoxShadow(
        color: AppColors.shadowLight,
        offset: Offset(-8, -8),
        blurRadius: 16,
      ),
    ],
  );

  // Used for smaller buttons or flat elements
  static BoxDecoration neumorphicFlat = BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(12),
    boxShadow: const [
      BoxShadow(
        color: AppColors.shadowDarkLighter,
        offset: Offset(6, 6),
        blurRadius: 12,
      ),
      BoxShadow(
        color: AppColors.shadowLight,
        offset: Offset(-6, -6),
        blurRadius: 12,
      ),
    ],
  );

  // Used for text inputs or active states
  // Note: Flutter doesn't have true 'inset' shadows natively out-of-the-box in BoxDecoration
  // A common workaround is a gradient or custom painter. We'll simulate with slightly darker background
  // or a package if strictly needed, but inner shadows are complex in raw Flutter.
  static BoxDecoration neumorphicInset = BoxDecoration(
      color: AppColors.white, // In HTML it says background: white, shadow inset
      borderRadius: BorderRadius.circular(12),
      // Standard shadow as fallback for inset
      boxShadow: [
        BoxShadow(
          color: AppColors.shadowDarkLighter.withValues(alpha: 0.5),
          offset: const Offset(2, 2),
          blurRadius: 4,
        ),
      ]);

  static BoxDecoration neumorphicChipActive = BoxDecoration(
    color: AppColors.primary,
    borderRadius: BorderRadius.circular(12),
    boxShadow: [
      const BoxShadow(
        color: Color(0xFF188D43),
        offset: Offset(4, 4),
        blurRadius: 8,
      ),
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.2),
        offset: const Offset(-2, -2),
        blurRadius: 6,
      ),
    ],
  );
}
