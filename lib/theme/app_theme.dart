import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Central color palette for the Musico dark theme (orange accent).
class AppColors {
  AppColors._();

  // Surfaces
  static const Color background = Color(0xFF0E0F13);
  static const Color surface = Color(0xFF181A20);
  static const Color surfaceLight = Color(0xFF22252E);
  static const Color surfaceHigh = Color(0xFF2B2F3A);

  // Brand / accent
  static const Color primary = Color(0xFFFF8A1E);
  static const Color primaryDark = Color(0xFFEC7A0C);
  static const Color primarySoft = Color(0x33FF8A1E);

  // Text
  static const Color textPrimary = Color(0xFFF6F7FA);
  static const Color textSecondary = Color(0xFF9A9FAC);
  static const Color textMuted = Color(0xFF5C616E);

  // Misc
  static const Color favorite = Color(0xFFFF5C8A);
  static const Color divider = Color(0xFF24272F);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFFA042), Color(0xFFFF7A00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Deterministic fallback gradient for art without embedded artwork.
  static LinearGradient artFallback(int seed) {
    const palettes = [
      [Color(0xFFFF8A1E), Color(0xFFB23E0C)],
      [Color(0xFF6A5BFF), Color(0xFF2B1E8C)],
      [Color(0xFFFF5C8A), Color(0xFF8C1E4A)],
      [Color(0xFF1EC2FF), Color(0xFF0C5A8C)],
      [Color(0xFF34D399), Color(0xFF0C7A52)],
      [Color(0xFFFFC94D), Color(0xFFB2820C)],
    ];
    final p = palettes[seed.abs() % palettes.length];
    return LinearGradient(
      colors: p,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }
}

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.primary,
        surface: AppColors.surface,
        onPrimary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.surfaceHigh,
        thumbColor: AppColors.primary,
        trackHeight: 3,
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
