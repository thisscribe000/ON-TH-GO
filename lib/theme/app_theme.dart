import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  static const Color background = Color(0xFFFAF7F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF4A5D3A);
  static const Color primaryLight = Color(0xFF7A8F6A);
  static const Color accent = Color(0xFFC9A24B);
  static const Color textPrimary = Color(0xFF2B2B24);
  static const Color textSecondary = Color(0xFF6E6B5E);
  static const Color divider = Color(0xFFE8E3D6);
  static const Color error = Color(0xFFB4534A);
  static const Color success = Color(0xFF4A5D3A);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primaryLight.withValues(alpha: 0.2),
      onPrimaryContainer: primary,
      secondary: accent,
      onSecondary: Colors.white,
      secondaryContainer: accent.withValues(alpha: 0.15),
      onSecondaryContainer: accent,
      surface: surface,
      onSurface: textPrimary,
      surfaceContainerHighest: background,
      error: error,
      onError: Colors.white,
      outline: divider,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.fraunces(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: textPrimary,
          letterSpacing: -0.3,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.fraunces(
          fontWeight: FontWeight.w700, fontSize: 32, color: textPrimary,
        ),
        displayMedium: GoogleFonts.fraunces(
          fontWeight: FontWeight.w600, fontSize: 28, color: textPrimary,
        ),
        displaySmall: GoogleFonts.fraunces(
          fontWeight: FontWeight.w600, fontSize: 24, color: textPrimary,
        ),
        headlineLarge: GoogleFonts.fraunces(
          fontWeight: FontWeight.w600, fontSize: 22, color: textPrimary,
        ),
        headlineMedium: GoogleFonts.fraunces(
          fontWeight: FontWeight.w600, fontSize: 20, color: textPrimary,
        ),
        headlineSmall: GoogleFonts.fraunces(
          fontWeight: FontWeight.w500, fontSize: 18, color: textPrimary,
        ),
        titleLarge: GoogleFonts.inter(
          fontWeight: FontWeight.w600, fontSize: 18, color: textPrimary,
        ),
        titleMedium: GoogleFonts.inter(
          fontWeight: FontWeight.w500, fontSize: 16, color: textPrimary,
        ),
        titleSmall: GoogleFonts.inter(
          fontWeight: FontWeight.w500, fontSize: 14, color: textPrimary,
        ),
        bodyLarge: GoogleFonts.inter(
          fontWeight: FontWeight.w400, fontSize: 16, color: textPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontWeight: FontWeight.w400, fontSize: 14, color: textPrimary,
        ),
        bodySmall: GoogleFonts.inter(
          fontWeight: FontWeight.w400, fontSize: 12, color: textSecondary,
        ),
        labelLarge: GoogleFonts.inter(
          fontWeight: FontWeight.w500, fontSize: 14, color: textPrimary,
        ),
        labelMedium: GoogleFonts.inter(
          fontWeight: FontWeight.w500, fontSize: 12, color: textPrimary,
        ),
        labelSmall: GoogleFonts.inter(
          fontWeight: FontWeight.w400, fontSize: 11, color: textSecondary,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0.5,
        shadowColor: Colors.black.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        shadowColor: Colors.black.withValues(alpha: 0.04),
        indicatorColor: primaryLight.withValues(alpha: 0.25),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: primary,
            );
          }
          return GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: textSecondary,
          );
        }),
      ),
    );
  }
}
