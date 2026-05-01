import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A class that contains all theme configurations for the educational application.
class AppTheme {
  AppTheme._();

  // Color Specifications from Design Theme

  // Primary Gradient Colors
  static const Color gradientStart = Color(0xFF6366F1); // Deep purple anchor
  static const Color gradientEnd = Color(0xFF8B5CF6); // Lighter purple

  // Text Colors
  static const Color primaryText = Color(0xFFFFFFFF); // Pure white
  static const Color textHighEmphasis = Color(0xFFFFFFFF); // 100% opacity white
  static const Color textMediumEmphasis = Color(
    0xB3FFFFFF,
  ); // 70% opacity white
  static const Color textDisabled = Color(0x61FFFFFF); // 38% opacity white

  // Navigation Colors
  static const Color navigationActive = Color(0xFFFFFFFF); // White
  static const Color navigationInactive = Color(
    0x80FFFFFF,
  ); // 50% opacity white

  // Character and Illustration Colors
  static const Color characterAccent = Color(0xFFFFE4B5); // Warm skin tone
  static const Color characterSecondary = Color(0xFF8B4513); // Rich brown
  static const Color globeBase = Color(0xFF4A90E2); // Ocean blue
  static const Color globeAccent = Color(0xFF90EE90); // Soft green

  // Interaction Colors
  static const Color interactionFeedback = Color(
    0x66FFFFFF,
  ); // 40% opacity white
  static const Color touchFeedback = Color(0x33FFFFFF); // 20% opacity white

  // Surface Colors
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1A1A2E);
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color backgroundDark = Color(0xFF0F0F1E);

  // Semantic Colors
  static const Color errorLight = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFEF4444);
  static const Color successLight = Color(0xFF10B981);
  static const Color successDark = Color(0xFF34D399);
  static const Color warningLight = Color(0xFFF59E0B);
  static const Color warningDark = Color(0xFFFBBF24);

  // Shadow and Divider Colors
  static const Color shadowLight = Color(0x0A000000); // Subtle elevation
  static const Color shadowDark = Color(0x1AFFFFFF);
  static const Color dividerLight = Color(0x1A000000); // 10% opacity
  static const Color dividerDark = Color(0x1AFFFFFF);

  // ── Night-sky background gradient ──────────────────────────────────────────
  static const Color bgDeepest  = Color(0xFF070520); // near-black deep navy
  static const Color bgDeep     = Color(0xFF0D0A30); // deep sky
  static const Color bgMid      = Color(0xFF1F1762); // mid violet
  static const Color bgHigh     = Color(0xFF352D8A); // violet
  static const Color bgViolet   = Color(0xFF6A5EC0); // soft violet glow

  // ── Primary CTA gradient (gold → deep amber) ───────────────────────────────
  static const Color ctaGold    = Color(0xFFFFE07A); // warm lemon top
  static const Color ctaAmber   = Color(0xFFFFAA28); // amber mid
  static const Color ctaBurnt   = Color(0xFFE07800); // deep orange base

  // ── Accent ─────────────────────────────────────────────────────────────────
  static const Color accentAmber = Color(0xFFFFD68A); // amber glow

  // ── Translucent glass surfaces ─────────────────────────────────────────────
  static const Color surfaceGlass    = Color(0x28FFFFFF); // ~16% white
  static const Color surfaceGlassDim = Color(0x1AFFFFFF); // ~10% white

  // ── White opacity utilities (text overlays, borders) ──────────────────────
  static const Color white80 = Color(0xCCFFFFFF); // 80% white
  static const Color white60 = Color(0x99FFFFFF);  // 60% white
  static const Color white25 = Color(0x40FFFFFF);  // 25% white
  static const Color white08 = Color(0x14FFFFFF);  // 8% white

  // ── Story-specific additions ───────────────────────────────────────────────
  // Warm cream glass for story recap card (distinct from cold surfaceGlass)
  static const Color storyCardWarm = Color(0x28FFFDE7);

  /// Light theme optimized for educational content
  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
    colorScheme: ColorScheme(
      brightness: Brightness.light,
      primary: gradientStart,
      onPrimary: primaryText,
      primaryContainer: gradientEnd,
      onPrimaryContainer: primaryText,
      secondary: globeBase,
      onSecondary: primaryText,
      secondaryContainer: globeAccent,
      onSecondaryContainer: backgroundDark,
      tertiary: characterAccent,
      onTertiary: backgroundDark,
      tertiaryContainer: characterSecondary,
      onTertiaryContainer: primaryText,
      error: errorLight,
      onError: primaryText,
      surface: surfaceLight,
      onSurface: backgroundDark,
      onSurfaceVariant: textMediumEmphasis.withValues(alpha: 0.6),
      outline: dividerLight,
      outlineVariant: dividerLight.withValues(alpha: 0.5),
      shadow: shadowLight,
      scrim: shadowLight,
      inverseSurface: surfaceDark,
      onInverseSurface: primaryText,
      inversePrimary: gradientEnd,
    ),
    scaffoldBackgroundColor: backgroundLight,
    cardColor: surfaceLight,
    dividerColor: dividerLight,

    // AppBar Theme
    appBarTheme: AppBarThemeData(
      backgroundColor: Colors.transparent,
      foregroundColor: primaryText,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.nunito(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: 0.15,
      ),
    ),

    // Card Theme with subtle elevation
    cardTheme: CardThemeData(
      color: surfaceLight,
      elevation: 2.0,
      shadowColor: shadowLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      margin: const EdgeInsets.all(8.0),
    ),

    // Bottom Navigation (if needed for main app)
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: surfaceLight,
      selectedItemColor: gradientStart,
      unselectedItemColor: textMediumEmphasis.withValues(alpha: 0.6),
      type: BottomNavigationBarType.fixed,
      elevation: 4.0,
      selectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
    ),

    // Floating Action Button
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: gradientEnd,
      foregroundColor: primaryText,
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
    ),

    // Button Themes
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: primaryText,
        backgroundColor: gradientStart,
        elevation: 2.0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(48, 48), // Touch-optimized for children
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        textStyle: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: gradientStart,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(48, 48),
        side: BorderSide(color: gradientStart.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        textStyle: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: gradientStart,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        textStyle: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),

    // Text Theme with Typography Standards
    textTheme: _buildTextTheme(isLight: true),

    // Input Decoration Theme
    inputDecorationTheme: InputDecorationThemeData(
      fillColor: surfaceLight,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(color: dividerLight.withValues(alpha: 0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(color: dividerLight.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: gradientStart, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: errorLight),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: errorLight, width: 2.0),
      ),
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textMediumEmphasis.withValues(alpha: 0.7),
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textDisabled,
      ),
    ),

    // Switch Theme
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientStart;
        }
        return dividerLight;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientStart.withValues(alpha: 0.5);
        }
        return dividerLight.withValues(alpha: 0.3);
      }),
    ),

    // Checkbox Theme
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientStart;
        }
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(primaryText),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.0)),
    ),

    // Radio Theme
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientStart;
        }
        return dividerLight;
      }),
    ),

    // Progress Indicator Theme
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: gradientStart,
      linearTrackColor: navigationInactive,
    ),

    // Slider Theme
    sliderTheme: SliderThemeData(
      activeTrackColor: gradientStart,
      thumbColor: gradientStart,
      overlayColor: gradientStart.withValues(alpha: 0.2),
      inactiveTrackColor: navigationInactive,
      trackHeight: 4.0,
    ),

    // Tab Bar Theme
    tabBarTheme: TabBarThemeData(
      labelColor: gradientStart,
      unselectedLabelColor: textMediumEmphasis.withValues(alpha: 0.6),
      indicatorColor: gradientStart,
      indicatorSize: TabBarIndicatorSize.label,
      labelStyle: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),

    // Tooltip Theme
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: backgroundDark.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: primaryText,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),

    // SnackBar Theme
    snackBarTheme: SnackBarThemeData(
      backgroundColor: backgroundDark,
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: primaryText,
      ),
      actionTextColor: gradientEnd,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      elevation: 4.0,
    ),

    // Dialog Theme
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceLight,
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      titleTextStyle: GoogleFonts.nunito(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: backgroundDark,
      ),
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: backgroundDark,
      ),
    ),
  );

  /// Dark theme optimized for low-light conditions
  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: ColorScheme(
      brightness: Brightness.dark,
      primary: gradientEnd,
      onPrimary: primaryText,
      primaryContainer: gradientStart,
      onPrimaryContainer: primaryText,
      secondary: globeBase,
      onSecondary: primaryText,
      secondaryContainer: globeAccent,
      onSecondaryContainer: backgroundDark,
      tertiary: characterAccent,
      onTertiary: backgroundDark,
      tertiaryContainer: characterSecondary,
      onTertiaryContainer: primaryText,
      error: errorDark,
      onError: backgroundDark,
      surface: surfaceDark,
      onSurface: primaryText,
      onSurfaceVariant: textMediumEmphasis,
      outline: dividerDark,
      outlineVariant: dividerDark.withValues(alpha: 0.5),
      shadow: shadowDark,
      scrim: shadowDark,
      inverseSurface: surfaceLight,
      onInverseSurface: backgroundDark,
      inversePrimary: gradientStart,
    ),
    scaffoldBackgroundColor: backgroundDark,
    cardColor: surfaceDark,
    dividerColor: dividerDark,

    // AppBar Theme
    appBarTheme: AppBarThemeData(
      backgroundColor: Colors.transparent,
      foregroundColor: primaryText,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.nunito(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: 0.15,
      ),
    ),

    // Card Theme
    cardTheme: CardThemeData(
      color: surfaceDark,
      elevation: 2.0,
      shadowColor: shadowDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      margin: const EdgeInsets.all(8.0),
    ),

    // Bottom Navigation
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: surfaceDark,
      selectedItemColor: gradientEnd,
      unselectedItemColor: textMediumEmphasis,
      type: BottomNavigationBarType.fixed,
      elevation: 4.0,
      selectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
    ),

    // Floating Action Button
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: gradientEnd,
      foregroundColor: primaryText,
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
    ),

    // Button Themes
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: primaryText,
        backgroundColor: gradientEnd,
        elevation: 2.0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        textStyle: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: gradientEnd,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(48, 48),
        side: BorderSide(color: gradientEnd.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        textStyle: GoogleFonts.nunito(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: gradientEnd,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        textStyle: GoogleFonts.nunito(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),

    // Text Theme
    textTheme: _buildTextTheme(isLight: false),

    // Input Decoration Theme
    inputDecorationTheme: InputDecorationThemeData(
      fillColor: surfaceDark,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(color: dividerDark.withValues(alpha: 0.5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(color: dividerDark.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: gradientEnd, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: errorDark),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: errorDark, width: 2.0),
      ),
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textMediumEmphasis,
      ),
      hintStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textDisabled,
      ),
    ),

    // Switch Theme
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientEnd;
        }
        return dividerDark;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientEnd.withValues(alpha: 0.5);
        }
        return dividerDark.withValues(alpha: 0.3);
      }),
    ),

    // Checkbox Theme
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientEnd;
        }
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(primaryText),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.0)),
    ),

    // Radio Theme
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return gradientEnd;
        }
        return dividerDark;
      }),
    ),

    // Progress Indicator Theme
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: gradientEnd,
      linearTrackColor: navigationInactive,
    ),

    // Slider Theme
    sliderTheme: SliderThemeData(
      activeTrackColor: gradientEnd,
      thumbColor: gradientEnd,
      overlayColor: gradientEnd.withValues(alpha: 0.2),
      inactiveTrackColor: navigationInactive,
      trackHeight: 4.0,
    ),

    // Tab Bar Theme
    tabBarTheme: TabBarThemeData(
      labelColor: gradientEnd,
      unselectedLabelColor: textMediumEmphasis,
      indicatorColor: gradientEnd,
      indicatorSize: TabBarIndicatorSize.label,
      labelStyle: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle: GoogleFonts.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),

    // Tooltip Theme
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: surfaceLight.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: backgroundDark,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),

    // SnackBar Theme
    snackBarTheme: SnackBarThemeData(
      backgroundColor: surfaceLight,
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: backgroundDark,
      ),
      actionTextColor: gradientStart,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      elevation: 4.0,
    ),

    // Dialog Theme
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceDark,
      elevation: 4.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      titleTextStyle: GoogleFonts.nunito(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primaryText,
      ),
      contentTextStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: primaryText,
      ),
    ),
  );

  /// Helper method to build text theme based on brightness
  /// Implements Typography Standards: Nunito for headings/captions, Inter for body, SF Pro Display for data
  static TextTheme _buildTextTheme({required bool isLight}) {
    final Color textHighEmphasis = isLight
        ? const Color(0xDE000000)
        : const Color(0xFFFFFFFF);
    final Color textMediumEmphasis = isLight
        ? const Color(0x99000000)
        : const Color(0xB3FFFFFF);
    final Color textDisabled = isLight
        ? const Color(0x61000000)
        : const Color(0x61FFFFFF);

    return TextTheme(
      // Display styles - Nunito for friendly, approachable headings
      displayLarge: GoogleFonts.nunito(
        fontSize: 57,
        fontWeight: FontWeight.w800,
        color: textHighEmphasis,
        letterSpacing: -0.25,
        height: 1.12,
      ),
      displayMedium: GoogleFonts.nunito(
        fontSize: 45,
        fontWeight: FontWeight.w800,
        color: textHighEmphasis,
        letterSpacing: 0,
        height: 1.16,
      ),
      displaySmall: GoogleFonts.nunito(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: 0,
        height: 1.22,
      ),

      // Headline styles - Nunito for section headers
      headlineLarge: GoogleFonts.nunito(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: 0,
        height: 1.25,
      ),
      headlineMedium: GoogleFonts.nunito(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: 0,
        height: 1.29,
      ),
      headlineSmall: GoogleFonts.nunito(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: 0,
        height: 1.33,
      ),

      // Title styles - Nunito for card titles and prominent labels
      titleLarge: GoogleFonts.nunito(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: 0,
        height: 1.27,
      ),
      titleMedium: GoogleFonts.nunito(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textHighEmphasis,
        letterSpacing: 0.15,
        height: 1.50,
      ),
      titleSmall: GoogleFonts.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textHighEmphasis,
        letterSpacing: 0.1,
        height: 1.43,
      ),

      // Body styles - Inter for optimal mobile readability
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: textHighEmphasis,
        letterSpacing: 0.5,
        height: 1.50,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textHighEmphasis,
        letterSpacing: 0.25,
        height: 1.43,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: textMediumEmphasis,
        letterSpacing: 0.4,
        height: 1.33,
      ),

      // Label styles - Nunito for captions and subtle text
      labelLarge: GoogleFonts.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: textHighEmphasis,
        letterSpacing: 0.1,
        height: 1.43,
      ),
      labelMedium: GoogleFonts.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: textMediumEmphasis,
        letterSpacing: 0.5,
        height: 1.33,
      ),
      labelSmall: GoogleFonts.nunito(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: textDisabled,
        letterSpacing: 0.5,
        height: 1.45,
      ),
    );
  }

  /// Gradient decoration for immersive backgrounds
  static BoxDecoration get gradientBackground => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [gradientStart, gradientEnd],
      stops: [0.0, 1.0],
    ),
  );

  /// 5-stop night-sky background gradient shared across Hub, Story, Draw screens
  static BoxDecoration get skyBackground => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0.0, 0.28, 0.55, 0.80, 1.0],
      colors: [bgDeepest, bgDeep, bgMid, bgHigh, bgViolet],
    ),
  );

  /// Primary CTA gradient colors (gold → amber → burnt orange)
  static const List<Color> ctaGradientColors = [ctaGold, ctaAmber, ctaBurnt];

  /// Animation duration constants following design specifications
  static const Duration feedbackDuration = Duration(milliseconds: 100);
  static const Duration transitionDuration = Duration(milliseconds: 200);
  static const Duration progressionDuration = Duration(milliseconds: 300);

  /// Border radius constants for consistent UI
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;

  /// Elevation constants for subtle depth hierarchy
  static const double elevationLow = 2.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;

  /// Touch target sizes optimized for children
  static const double minTouchTarget = 48.0;
  static const double touchTargetSpacing = 16.0;

  // ── Story animation timing ─────────────────────────────────────────────────
  static const Duration storyEntranceDuration = Duration(milliseconds: 600);
  static const Duration storyStaggerDelay    = Duration(milliseconds: 150);

  // ── Story text styles ──────────────────────────────────────────────────────

  /// Lora serif — immersive story narrative body text
  static TextStyle get storyBodyStyle => GoogleFonts.lora(
    fontSize: 17,
    height: 1.85,
    fontWeight: FontWeight.w400,
    color: white80,
  );

  /// Lora italic — story recap / plot_so_far summaries
  static TextStyle get storyBodyItalic => GoogleFonts.lora(
    fontSize: 15,
    height: 1.75,
    fontStyle: FontStyle.italic,
    color: white80,
  );

  // ── Glass card decoration ──────────────────────────────────────────────────

  static BoxDecoration glassCard({double radius = 24, Color? bg}) => BoxDecoration(
    color: bg ?? surfaceGlass,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: white25),
  );
}
