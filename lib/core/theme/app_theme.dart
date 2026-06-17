import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────────────────────────
//  COLOUR PALETTE
// ─────────────────────────────────────────────

class AppColors {
  AppColors._();

  // Primary brand – deep indigo / violet
  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryLight = Color(0xFF9D97FF);
  static const Color primaryDark = Color(0xFF4A43CC);
  static const Color primaryContainer = Color(0xFFEDECFF);

  // Secondary – warm amber
  static const Color secondary = Color(0xFFFFB347);
  static const Color secondaryContainer = Color(0xFFFFF3E0);

  // Accent – teal
  static const Color accent = Color(0xFF26C6DA);
  static const Color accentContainer = Color(0xFFE0F7FA);

  // Semantic
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error = Color(0xFFEF5350);
  static const Color info = Color(0xFF42A5F5);

  // Neutrals – Light
  static const Color surfaceLight = Color(0xFFFAF9FF);
  static const Color backgroundLight = Color(0xFFF5F4FF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color dividerLight = Color(0xFFE8E7F5);
  static const Color textPrimaryLight = Color(0xFF1A1730);
  static const Color textSecondaryLight = Color(0xFF6B6882);
  static const Color textHintLight = Color(0xFFAFADC6);

  // Neutrals – Dark
  static const Color surfaceDark = Color(0xFF1A1730);
  static const Color backgroundDark = Color(0xFF120F24);
  static const Color cardDark = Color(0xFF231E3D);
  static const Color dividerDark = Color(0xFF2E2950);
  static const Color textPrimaryDark = Color(0xFFF0EEFF);
  static const Color textSecondaryDark = Color(0xFFADABCC);
  static const Color textHintDark = Color(0xFF6B6882);

  // Gradient stops
  static const List<Color> primaryGradient = [
    Color(0xFF6C63FF),
    Color(0xFF9D63FF),
  ];
  static const List<Color> splashGradient = [
    Color(0xFF120F24),
    Color(0xFF1A1730),
    Color(0xFF231E3D),
  ];
}

// ─────────────────────────────────────────────
//  GRADIENTS
// ─────────────────────────────────────────────

class AppGradients {
  AppGradients._();

  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: AppColors.primaryGradient,
  );

  static const LinearGradient splash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: AppColors.splashGradient,
  );

  static const LinearGradient card = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C63FF), Color(0xFF26C6DA)],
  );
}

// ─────────────────────────────────────────────
//  TEXT STYLES
// ─────────────────────────────────────────────

class AppTextStyles {
  AppTextStyles._();

  static TextStyle displayLarge(Color color) =>
      GoogleFonts.nunito(fontSize: 32, fontWeight: FontWeight.w800, color: color, height: 1.2);

  static TextStyle displayMedium(Color color) =>
      GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w700, color: color, height: 1.25);

  static TextStyle headlineLarge(Color color) =>
      GoogleFonts.nunito(fontSize: 24, fontWeight: FontWeight.w700, color: color, height: 1.3);

  static TextStyle headlineMedium(Color color) =>
      GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w600, color: color, height: 1.35);

  static TextStyle titleLarge(Color color) =>
      GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.w600, color: color, height: 1.4);

  static TextStyle titleMedium(Color color) =>
      GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w600, color: color, height: 1.4);

  static TextStyle bodyLarge(Color color) =>
      GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w400, color: color, height: 1.5);

  static TextStyle bodyMedium(Color color) =>
      GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w400, color: color, height: 1.5);

  static TextStyle bodySmall(Color color) =>
      GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w400, color: color, height: 1.5);

  static TextStyle labelLarge(Color color) =>
      GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.5);

  static TextStyle labelMedium(Color color) =>
      GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: color, letterSpacing: 0.3);
}

// ─────────────────────────────────────────────
//  THEME DATA
// ─────────────────────────────────────────────

class AppTheme {
  AppTheme._();

  static ThemeData get light => _buildTheme(Brightness.light);
  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: isDark ? AppColors.primaryDark : AppColors.primaryContainer,
      onPrimaryContainer: isDark ? AppColors.primaryLight : AppColors.primaryDark,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: isDark ? const Color(0xFF3D3000) : AppColors.secondaryContainer,
      onSecondaryContainer: isDark ? AppColors.secondary : const Color(0xFF5C3D00),
      tertiary: AppColors.accent,
      onTertiary: Colors.white,
      tertiaryContainer: isDark ? const Color(0xFF003B40) : AppColors.accentContainer,
      onTertiaryContainer: isDark ? AppColors.accent : const Color(0xFF00363C),
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: isDark ? const Color(0xFF4D0000) : const Color(0xFFFFEDED),
      onErrorContainer: isDark ? const Color(0xFFFFADAD) : const Color(0xFF7A0000),
      surface: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      onSurface: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
      onSurfaceVariant: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
      outline: isDark ? AppColors.dividerDark : AppColors.dividerLight,
      outlineVariant: isDark ? const Color(0xFF2A2550) : const Color(0xFFE0DFF5),
      shadow: Colors.black.withAlpha(isDark ? 80 : 30),
      inverseSurface: isDark ? AppColors.surfaceLight : AppColors.surfaceDark,
      onInverseSurface: isDark ? AppColors.textPrimaryLight : AppColors.textPrimaryDark,
      inversePrimary: isDark ? AppColors.primary : AppColors.primaryLight,
      surfaceTint: AppColors.primary,
    );

    final baseTextTheme = GoogleFonts.nunitoTextTheme();
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: brightness,
      scaffoldBackgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      textTheme: baseTextTheme
          .copyWith(
            displayLarge: baseTextTheme.displayLarge?.copyWith(color: textColor),
            displayMedium: baseTextTheme.displayMedium?.copyWith(color: textColor),
            displaySmall: baseTextTheme.displaySmall?.copyWith(color: textColor),
            headlineLarge: baseTextTheme.headlineLarge?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
            headlineMedium: baseTextTheme.headlineMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
            headlineSmall: baseTextTheme.headlineSmall?.copyWith(color: textColor),
            titleLarge: baseTextTheme.titleLarge?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
            titleMedium: baseTextTheme.titleMedium?.copyWith(color: textColor),
            bodyLarge: baseTextTheme.bodyLarge?.copyWith(color: textColor),
            bodyMedium: baseTextTheme.bodyMedium?.copyWith(color: textColor),
            bodySmall: baseTextTheme.bodySmall?.copyWith(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          )
          .apply(fontFamily: GoogleFonts.nunito().fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        foregroundColor: textColor,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: AppColors.primary.withAlpha(30),
        centerTitle: false,
        titleTextStyle: GoogleFonts.nunito(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
            width: 1,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: AppColors.primary.withAlpha(80),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        labelStyle: GoogleFonts.nunito(
          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: GoogleFonts.nunito(
          color: isDark ? AppColors.textHintDark : AppColors.textHintLight,
          fontWeight: FontWeight.w400,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w700),
        unselectedLabelStyle: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        indicatorColor: AppColors.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            );
          }
          return GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primary);
          }
          return IconThemeData(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          );
        }),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? AppColors.cardDark : AppColors.primaryContainer,
        selectedColor: AppColors.primary,
        labelStyle: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.cardDark : AppColors.textPrimaryLight,
        contentTextStyle: GoogleFonts.nunito(
          color: isDark ? AppColors.textPrimaryDark : Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        titleTextStyle: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        subtitleTextStyle: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
        ),
      ),
    );
  }
}
