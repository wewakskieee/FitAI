import 'package:material_ui/material_ui.dart';

/// FitAI brand & dark-mode color palette tokens.
class FitAiColors {
  const FitAiColors._();

  static const Color primary = Color(0xFFB7F34A);
  static const Color primaryDark = Color(0xFF86B82E);
  static const Color onPrimary = Color(0xFF0B0F0D);

  static const Color background = Color(0xFF0B0F0D);
  static const Color surface = Color(0xFF141A16);
  static const Color surfaceElevated = Color(0xFF1C241E);

  static const Color textPrimary = Color(0xFFF5F7F4);
  static const Color textSecondary = Color(0xFF9BA69D);
  static const Color border = Color(0xFF27312A);

  static const Color error = Color(0xFFF87171);
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFBBF24);
  static const Color info = Color(0xFF60A5FA);
}

/// Consistent spacing scale across FitAI screens.
class FitAiSpacing {
  const FitAiSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}

/// Consistent corner radii across FitAI cards, buttons, and inputs.
class FitAiRadius {
  const FitAiRadius._();

  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double pill = 999;
}

/// Centralized Material 3 dark theme for FitAI ("Your Intelligent Fitness Companion.").
class FitAiTheme {
  const FitAiTheme._();

  static const String brandName = 'FitAI';
  static const String tagline = 'Your Intelligent Fitness Companion.';
  static const List<String> fontFallback = ['Inter', 'Roboto', 'sans-serif'];

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: FitAiColors.primary,
      onPrimary: FitAiColors.onPrimary,
      primaryContainer: FitAiColors.surfaceElevated,
      onPrimaryContainer: FitAiColors.primary,
      secondary: FitAiColors.primaryDark,
      onSecondary: FitAiColors.onPrimary,
      secondaryContainer: FitAiColors.surfaceElevated,
      onSecondaryContainer: FitAiColors.textPrimary,
      tertiary: FitAiColors.success,
      onTertiary: FitAiColors.onPrimary,
      tertiaryContainer: FitAiColors.surfaceElevated,
      onTertiaryContainer: FitAiColors.success,
      error: FitAiColors.error,
      onError: FitAiColors.onPrimary,
      errorContainer: Color(0xFF3A1A1A),
      onErrorContainer: FitAiColors.error,
      surface: FitAiColors.surface,
      onSurface: FitAiColors.textPrimary,
      surfaceContainerLowest: FitAiColors.background,
      surfaceContainerLow: FitAiColors.surface,
      surfaceContainer: FitAiColors.surface,
      surfaceContainerHigh: FitAiColors.surfaceElevated,
      surfaceContainerHighest: FitAiColors.surfaceElevated,
      onSurfaceVariant: FitAiColors.textSecondary,
      outline: FitAiColors.border,
      outlineVariant: FitAiColors.border,
      shadow: Colors.black,
      scrim: Colors.black87,
      inverseSurface: FitAiColors.textPrimary,
      onInverseSurface: FitAiColors.background,
      inversePrimary: FitAiColors.primaryDark,
    );

    final baseTextTheme = ThemeData.dark(useMaterial3: true).textTheme.apply(
      bodyColor: FitAiColors.textPrimary,
      displayColor: FitAiColors.textPrimary,
      fontFamilyFallback: fontFallback,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FitAiColors.background,
      fontFamily: 'Inter',
      textTheme: baseTextTheme.copyWith(
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: FitAiColors.textPrimary,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: FitAiColors.textPrimary,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: FitAiColors.textPrimary,
        ),
        titleSmall: baseTextTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: FitAiColors.textPrimary,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          color: FitAiColors.textPrimary,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          color: FitAiColors.textSecondary,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: FitAiColors.background,
        foregroundColor: FitAiColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: FitAiColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.lg),
          side: const BorderSide(color: FitAiColors.border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: FitAiColors.surface,
        indicatorColor: FitAiColors.primary.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? FitAiColors.primary : FitAiColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: isSelected ? FitAiColors.primary : FitAiColors.textSecondary,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FitAiColors.surfaceElevated,
        labelStyle: const TextStyle(color: FitAiColors.textSecondary),
        hintStyle: TextStyle(
          color: FitAiColors.textSecondary.withValues(alpha: 0.7),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.md),
          borderSide: const BorderSide(color: FitAiColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.md),
          borderSide: const BorderSide(color: FitAiColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.md),
          borderSide: const BorderSide(color: FitAiColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.md),
          borderSide: const BorderSide(color: FitAiColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.md),
          borderSide: const BorderSide(color: FitAiColors.error, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: FitAiColors.surfaceElevated,
        selectedColor: FitAiColors.primary.withValues(alpha: 0.18),
        side: const BorderSide(color: FitAiColors.border),
        labelStyle: const TextStyle(color: FitAiColors.textPrimary),
        secondaryLabelStyle: const TextStyle(color: FitAiColors.primary),
        checkmarkColor: FitAiColors.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.pill),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FitAiColors.primary;
            }
            return FitAiColors.surfaceElevated;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return FitAiColors.onPrimary;
            }
            return FitAiColors.textPrimary;
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: FitAiColors.border),
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FitAiColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FitAiColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: FitAiColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FitAiRadius.md),
          side: const BorderSide(color: FitAiColors.border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(
        color: FitAiColors.border,
        thickness: 1,
      ),
    );
  }
}
