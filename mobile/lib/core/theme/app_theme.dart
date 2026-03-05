import 'package:flutter/material.dart';

/// Bariatric Platform design system.
///
/// Color palette inspired by rodrigomunozdr.cl:
///   — Primary: vivid cyan-blue  #0569B3 (WCAG AA: 5.2:1)
///   — Secondary: vivid purple   #7B35C2 (WCAG AA: 6.2:1)
///   — Brand gradient: #0693E3 → #9B51E0 (site's header gradient)
///   — Dark surface: #32373C (site's charcoal, used for footer/dark elements)
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // Brand colors — derived from rodrigomunozdr.cl
  // ---------------------------------------------------------------------------

  /// Primary: vivid cyan-blue — medical trust, matches site's dominant blue.
  /// Darkened from #0693E3 to #0569B3 to achieve WCAG AA (5.2:1 on white).
  static const Color primary = Color(0xFF0569B3);
  static const Color primaryLight = Color(0xFF0693E3);  // site's exact blue
  static const Color primaryDark = Color(0xFF034A8C);
  static const Color primaryContainer = Color(0xFFD6EDFF);
  static const Color onPrimary = Colors.white;

  /// Secondary: vivid purple — matches site's gradient endpoint #9B51E0.
  /// Darkened to #7B35C2 for WCAG AA (6.2:1 on white).
  static const Color secondary = Color(0xFF7B35C2);
  static const Color secondaryLight = Color(0xFF9B51E0); // site's exact purple
  static const Color secondaryDark = Color(0xFF551D99);
  static const Color secondaryContainer = Color(0xFFEDD9FF);
  static const Color onSecondary = Colors.white;

  /// Brand gradient: cyan-blue → vivid purple (site's hero gradient).
  static const Color gradientStart = Color(0xFF0693E3);
  static const Color gradientEnd = Color(0xFF9B51E0);

  /// Dark charcoal (site's #32373C — buttons, footer, dark elements).
  static const Color darkCharcoal = Color(0xFF32373C);

  /// Surface and background — clean white with a faint blue tint.
  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF2F7FC);
  static const Color surfaceVariant = Color(0xFFE8F0FB);

  /// Risk tier colors (semantic — unchanged for clinical clarity).
  static const Color riskLow = Color(0xFF2E7D32);    // WCAG AA on white
  static const Color riskMedium = Color(0xFFE65100); // WCAG AA on white
  static const Color riskHigh = Color(0xFFC62828);   // WCAG AA on white

  /// Semantic colors
  static const Color error = Color(0xFFB71C1C);
  static const Color onError = Colors.white;
  static const Color success = Color(0xFF1B5E20);
  static const Color warning = Color(0xFFE65100);
  static const Color info = Color(0xFF0569B3);

  /// Text colors — charcoal-tinted for medical readability.
  static const Color textPrimary = Color(0xFF1C2025);    // ~17:1 on white
  static const Color textSecondary = Color(0xFF505B6A);  // ~7:1 on white
  static const Color textDisabled = Color(0xFF9EA7B3);   // decorative only
  static const Color textOnDark = Colors.white;

  // ---------------------------------------------------------------------------
  // Brand gradient helper
  // ---------------------------------------------------------------------------

  static LinearGradient get brandGradient => const LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get brandGradientVertical => const LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  // ---------------------------------------------------------------------------
  // Spacing
  // ---------------------------------------------------------------------------

  static const double spaceXS = 4.0;
  static const double spaceSM = 8.0;
  static const double spaceMD = 16.0;
  static const double spaceLG = 24.0;
  static const double spaceXL = 32.0;
  static const double spaceXXL = 48.0;

  // ---------------------------------------------------------------------------
  // Border radius
  // ---------------------------------------------------------------------------

  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 24.0;

  static const BorderRadius borderRadiusSM =
      BorderRadius.all(Radius.circular(radiusSM));
  static const BorderRadius borderRadiusMD =
      BorderRadius.all(Radius.circular(radiusMD));
  static const BorderRadius borderRadiusLG =
      BorderRadius.all(Radius.circular(radiusLG));

  // ---------------------------------------------------------------------------
  // Elevation
  // ---------------------------------------------------------------------------

  static const double elevationCard = 1.0;
  static const double elevationModal = 8.0;
  static const double elevationFAB = 6.0;

  // ---------------------------------------------------------------------------
  // ThemeData
  // ---------------------------------------------------------------------------

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme(
          brightness: Brightness.light,
          primary: primary,
          onPrimary: onPrimary,
          primaryContainer: primaryContainer,
          onPrimaryContainer: primaryDark,
          secondary: secondary,
          onSecondary: onSecondary,
          secondaryContainer: secondaryContainer,
          onSecondaryContainer: secondaryDark,
          tertiary: const Color(0xFF5D4037),
          onTertiary: Colors.white,
          tertiaryContainer: const Color(0xFFD7CCC8),
          onTertiaryContainer: const Color(0xFF3E2723),
          error: error,
          onError: onError,
          errorContainer: const Color(0xFFFFEBEE),
          onErrorContainer: const Color(0xFFB71C1C),
          surface: surface,
          onSurface: textPrimary,
          surfaceContainerHighest: surfaceVariant,
          onSurfaceVariant: textSecondary,
          outline: const Color(0xFFBEC8D6),
          outlineVariant: const Color(0xFFDDE4EE),
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: darkCharcoal,
          onInverseSurface: Colors.white,
          inversePrimary: primaryLight,
        ),
        fontFamily: 'Inter',
        textTheme: _textTheme,
        appBarTheme: _appBarTheme,
        cardTheme: _cardTheme,
        elevatedButtonTheme: _elevatedButtonTheme,
        outlinedButtonTheme: _outlinedButtonTheme,
        textButtonTheme: _textButtonTheme,
        inputDecorationTheme: _inputDecorationTheme,
        chipTheme: _chipTheme,
        navigationBarTheme: _navigationBarTheme,
        scaffoldBackgroundColor: background,
        dividerTheme: const DividerThemeData(
          color: Color(0xFFDDE4EE),
          thickness: 1.0,
        ),
      );

  // ---------------------------------------------------------------------------
  // Text theme
  // ---------------------------------------------------------------------------

  static const TextTheme _textTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 57, fontWeight: FontWeight.w400, color: textPrimary, height: 1.12,
    ),
    displayMedium: TextStyle(
      fontSize: 45, fontWeight: FontWeight.w400, color: textPrimary, height: 1.16,
    ),
    displaySmall: TextStyle(
      fontSize: 36, fontWeight: FontWeight.w400, color: textPrimary, height: 1.22,
    ),
    headlineLarge: TextStyle(
      fontSize: 32, fontWeight: FontWeight.w600, color: textPrimary, height: 1.25,
    ),
    headlineMedium: TextStyle(
      fontSize: 28, fontWeight: FontWeight.w600, color: textPrimary, height: 1.29,
    ),
    headlineSmall: TextStyle(
      fontSize: 24, fontWeight: FontWeight.w600, color: textPrimary, height: 1.33,
    ),
    titleLarge: TextStyle(
      fontSize: 22, fontWeight: FontWeight.w600, color: textPrimary, height: 1.27,
    ),
    titleMedium: TextStyle(
      fontSize: 16, fontWeight: FontWeight.w500, color: textPrimary, height: 1.5,
      letterSpacing: 0.15,
    ),
    titleSmall: TextStyle(
      fontSize: 14, fontWeight: FontWeight.w500, color: textPrimary, height: 1.43,
      letterSpacing: 0.1,
    ),
    bodyLarge: TextStyle(
      fontSize: 16, fontWeight: FontWeight.w400, color: textPrimary, height: 1.5,
      letterSpacing: 0.5,
    ),
    bodyMedium: TextStyle(
      fontSize: 14, fontWeight: FontWeight.w400, color: textPrimary, height: 1.43,
      letterSpacing: 0.25,
    ),
    bodySmall: TextStyle(
      fontSize: 12, fontWeight: FontWeight.w400, color: textSecondary, height: 1.33,
      letterSpacing: 0.4,
    ),
    labelLarge: TextStyle(
      fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary, height: 1.43,
      letterSpacing: 0.1,
    ),
    labelMedium: TextStyle(
      fontSize: 12, fontWeight: FontWeight.w500, color: textPrimary, height: 1.33,
      letterSpacing: 0.5,
    ),
    labelSmall: TextStyle(
      fontSize: 11, fontWeight: FontWeight.w500, color: textSecondary, height: 1.45,
      letterSpacing: 0.5,
    ),
  );

  // ---------------------------------------------------------------------------
  // Component themes
  // ---------------------------------------------------------------------------

  static const AppBarTheme _appBarTheme = AppBarTheme(
    backgroundColor: surface,
    foregroundColor: textPrimary,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: textPrimary,
    ),
  );

  static final CardThemeData _cardTheme = CardThemeData(
    elevation: elevationCard,
    shape: RoundedRectangleBorder(borderRadius: borderRadiusMD),
    color: surface,
    surfaceTintColor: Colors.transparent,
    margin: const EdgeInsets.symmetric(
      horizontal: spaceSM,
      vertical: spaceXS,
    ),
  );

  static final ElevatedButtonThemeData _elevatedButtonTheme =
      ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: onPrimary,
      elevation: 0,
      minimumSize: const Size(double.infinity, 52),
      shape: const RoundedRectangleBorder(borderRadius: borderRadiusMD),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),
  );

  static final OutlinedButtonThemeData _outlinedButtonTheme =
      OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: primary,
      side: const BorderSide(color: primary, width: 1.5),
      minimumSize: const Size(double.infinity, 52),
      shape: const RoundedRectangleBorder(borderRadius: borderRadiusMD),
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),
  );

  static final TextButtonThemeData _textButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: primary,
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
      ),
    ),
  );

  static final InputDecorationTheme _inputDecorationTheme =
      InputDecorationTheme(
    filled: true,
    fillColor: surfaceVariant,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: spaceMD,
      vertical: spaceMD,
    ),
    border: OutlineInputBorder(
      borderRadius: borderRadiusMD,
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: borderRadiusMD,
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: borderRadiusMD,
      borderSide: const BorderSide(color: primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: borderRadiusMD,
      borderSide: const BorderSide(color: error, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: borderRadiusMD,
      borderSide: const BorderSide(color: error, width: 2),
    ),
    labelStyle: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      color: textSecondary,
    ),
    hintStyle: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      color: textDisabled,
    ),
    errorStyle: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      color: error,
    ),
  );

  static const ChipThemeData _chipTheme = ChipThemeData(
    backgroundColor: surfaceVariant,
    selectedColor: primaryContainer,
    // Explicit color so M3 never resolves to a tinted/white token
    // that becomes invisible on light chip backgrounds.
    labelStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: textPrimary,
    ),
    secondaryLabelStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: primaryDark,
    ),
    checkmarkColor: primaryDark,
    padding: EdgeInsets.symmetric(
      horizontal: spaceSM,
      vertical: spaceXS,
    ),
  );

  static final NavigationBarThemeData _navigationBarTheme =
      NavigationBarThemeData(
    backgroundColor: surface,
    indicatorColor: primaryContainer,
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        color: selected ? primaryDark : textSecondary,
      );
    }),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return IconThemeData(
        color: selected ? primaryDark : textSecondary,
        size: 24,
      );
    }),
  );

  // ---------------------------------------------------------------------------
  // Risk tier color helpers
  // ---------------------------------------------------------------------------

  static Color riskColor(String riskTier) {
    switch (riskTier.toLowerCase()) {
      case 'high':
      case 'alto':
        return riskHigh;
      case 'medium':
      case 'medio':
        return riskMedium;
      default:
        return riskLow;
    }
  }

  static Color riskBackgroundColor(String riskTier) {
    switch (riskTier.toLowerCase()) {
      case 'high':
      case 'alto':
        return const Color(0xFFFFEBEE);
      case 'medium':
      case 'medio':
        return const Color(0xFFFFF3E0);
      default:
        return const Color(0xFFE8F5E9);
    }
  }
}
