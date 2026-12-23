import 'package:material_ui/material_ui.dart';

import '../design_system/tokens.dart';

export '../design_system/tokens.dart';

/// Selectable accent themes on the warm ivory / burgundy design system.
/// Burgundy (the reference design language) is the default; the others are
/// user-selectable alternatives kept from the previous iteration.
enum AccentTheme {
  burgundy(
    'Burgundy',
    Color(0xFF781F2A),
    Color(0xFF57151D),
    Color(0xFFF0E5E2),
    Color(0xFFE3C9C4),
  ),
  yellow(
    'Yellow',
    Color(0xFFB8860B),
    Color(0xFF8A6508),
    Color(0xFFFFF6D6),
    Color(0xFFE8D48A),
  ),
  lavender(
    'Lavender',
    Color(0xFF6D5BD0),
    Color(0xFF5242A8),
    Color(0xFFEFEBFC),
    Color(0xFFD5CBF5),
  ),
  emerald(
    'Emerald',
    Color(0xFF1E7A5A),
    Color(0xFF14573F),
    Color(0xFFE6F2EC),
    Color(0xFFBFE0D2),
  ),
  orange(
    'Warm Orange',
    Color(0xFFC25E1E),
    Color(0xFF9A4A14),
    Color(0xFFFCEFE4),
    Color(0xFFF2D3B8),
  ),
  // Legacy saved value from the previous iteration maps to burgundy.
  maroon(
    'Deep Red',
    Color(0xFF781F2A),
    Color(0xFF57151D),
    Color(0xFFF0E5E2),
    Color(0xFFE3C9C4),
  );

  const AccentTheme(
    this.label,
    this.primary,
    this.deep,
    this.soft,
    this.border,
  );
  final String label;
  final Color primary;
  final Color deep;
  final Color soft;
  final Color border;

  /// Foreground on [primary]; every accent is dark enough for white.
  final Color onPrimary = Colors.white;

  /// Themes shown in the picker (legacy [maroon] excluded).
  static List<AccentTheme> get selectable =>
      values.where((a) => a != AccentTheme.maroon).toList();

  static AccentTheme fromName(String? name) => AccentTheme.values.firstWhere(
    (a) => a.name == name,
    orElse: () => AccentTheme.burgundy,
  );
}

/// Centralized design tokens — pastel reference system.
///
/// Reference: #F4F3F0 ground, lavender #DCD1ED / mint #C8DFDC /
/// yellow #F8E5A5 / blue #B9C6E3 pastel cards, white rounded 20–24
/// cards, charcoal pill and circle actions, italic welcome, and a
/// floating nav whose selected tab is a black disc. Burgundy remains
/// the selectable accent identity for non-home surfaces.
class AppTheme {
  AppTheme._();

  // Palette
  static const Color background = Color(0xFFF8F5F0);
  static const Color surface = Color(0xFFFFFEFC);
  static const Color primary = Color(0xFF781F2A);
  static const Color primaryDark = Color(0xFF57151D);
  static const Color ink = Color(0xFF211D1B);
  static const Color muted = Color(0xFF817873);
  static const Color border = Color(0xFFE9E1D9);
  static const Color softAccent = Color(0xFFF0E5E2);
  static const Color chipFill = Color(0xFFF1EAE3);
  static const Color fieldFill = Color(0xFFF5EFE8);
  static const Color danger = Color(0xFFB3261E);
  static const Color dangerSoft = Color(0xFFFBEAEA);
  static const Color warning = Color(0xFF9A6206);
  static const Color warningSoft = Color(0xFFFFF3D6);
  static const Color success = Color(0xFF1E7A5A);
  static const Color successSoft = Color(0xFFE6F2EC);
  static const Color star = Color(0xFFF2A93B);

  // Pastel reference family.
  static const Color pastelBackground = Color(0xFFF4F3F0);
  static const Color pastelLavender = Color(0xFFDCD1ED);
  static const Color pastelMint = Color(0xFFC8DFDC);
  static const Color pastelYellow = Color(0xFFF8E5A5);
  static const Color pastelBlue = Color(0xFFB9C6E3);
  static const Color charcoal = Color(0xFF202124);

  // Compatibility aliases (previous token names used across screens)
  static const Color cream = background;
  static const Color oat = background;
  static const Color lavenderTint = softAccent;
  static const Color lavender = softAccent;
  static const Color darkPill = primary;
  static const Color paper = surface;
  static const Color forest = ink;
  static const Color black = ink;
  static const Color softText = muted;
  static const Color bodyText = ink;
  static const Color lightBackground = background;
  static const Color lightSurface = surface;
  static const Color darkText = ink;
  static const Color greyText = muted;
  static const Color lightBorder = border;

  // Radii / spacing
  static const double radiusCard = 24;
  static const double radiusPhoto = 16;
  static const double radiusField = 999; // pill fields
  static const double radiusPill = 999;
  static const double screenPadding = 20;
  static const double sectionGap = 28;

  static const String fontFamily = 'Manrope';

  static List<BoxShadow> get cardShadow => const [
    BoxShadow(color: Color(0x0F3A2A24), blurRadius: 18, offset: Offset(0, 6)),
  ];

  /// Legacy accent entry point, kept for existing callers/tests.
  static ThemeData themeFor(AccentTheme accent) =>
      themeForPalette(VetThemeId.fromName(accent.name).palette);

  static ThemeData themeForId(VetThemeId id) => themeForPalette(id.palette);

  static ThemeData themeForPalette(VetPalette p) {
    final accent = (
      primary: p.primary,
      deep: p.primaryDeep,
      soft: p.primarySoft,
      border: p.border,
      onPrimary: p.onPrimary,
    );
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.primary,
          brightness: p.brightness,
        ).copyWith(
          primary: p.primary,
          onPrimary: p.onPrimary,
          secondary: p.primarySoft,
          onSecondary: p.primaryDeep,
          tertiary: p.accent,
          surface: p.surface,
          onSurface: p.ink,
          outline: p.border,
          error: p.danger,
          onError: p.isDark ? const Color(0xFF3A0E12) : Colors.white,
        );
    final textTheme = TextTheme(
      displaySmall: TextStyle(
        color: p.ink,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        height: 1.12,
        letterSpacing: -0.5,
      ),
      headlineLarge: TextStyle(
        color: p.ink,
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: -0.4,
      ),
      headlineMedium: TextStyle(
        color: p.ink,
        fontSize: 23,
        fontWeight: FontWeight.w800,
        height: 1.2,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        color: p.ink,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        color: p.ink,
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        color: p.ink,
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(color: p.ink, fontSize: 15, height: 1.5),
      bodyMedium: TextStyle(color: p.muted, fontSize: 13.5, height: 1.5),
      bodySmall: TextStyle(color: p.muted, fontSize: 12.5, height: 1.45),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      labelMedium: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      fontFamily: fontFamily,
      extensions: [p],
      colorScheme: scheme,
      scaffoldBackgroundColor: p.pastelBackground,
      canvasColor: p.pastelBackground,
      cardColor: p.surface,
      dividerColor: p.border,
      appBarTheme: AppBarTheme(
        backgroundColor: p.pastelBackground,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          fontFamily: fontFamily,
        ),
      ),
      textTheme: textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.charcoal,
          foregroundColor: p.onCharcoal,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.charcoal,
          foregroundColor: p.onCharcoal,
          minimumSize: const Size(64, 54),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent.deep,
          backgroundColor: p.surface,
          minimumSize: const Size(64, 54),
          side: BorderSide(color: accent.border, width: 1.4),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent.deep,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.fieldFill,
        hintStyle: TextStyle(color: p.muted, fontSize: 14.5),
        labelStyle: TextStyle(color: p.muted, fontSize: 14.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: accent.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: p.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: p.danger, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.chipFill,
        selectedColor: p.charcoal,
        checkmarkColor: p.onCharcoal,
        side: BorderSide.none,
        labelStyle: TextStyle(
          color: p.ink,
          fontWeight: FontWeight.w700,
          fontFamily: fontFamily,
        ),
        secondaryLabelStyle: TextStyle(
          color: p.onCharcoal,
          fontWeight: FontWeight.w700,
          fontFamily: fontFamily,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusPill),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: accent.deep,
          selectedBackgroundColor: p.charcoal,
          selectedForegroundColor: p.onCharcoal,
          side: BorderSide(color: p.border),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusPill),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent.primary,
        inactiveTrackColor: p.border,
        thumbColor: accent.primary,
        overlayColor: accent.soft,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? accent.primary : null,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: p.border, width: 1.4),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : p.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? accent.primary : p.border,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.charcoal,
        contentTextStyle: TextStyle(
          color: p.onCharcoal,
          fontWeight: FontWeight.w600,
          fontFamily: fontFamily,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.pastelBackground,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: p.border),
        ),
      ),
    );
  }

  static ThemeData get lightTheme => themeFor(AccentTheme.burgundy);
  static ThemeData get darkTheme => themeForId(VetThemeId.midnight);
}

extension AccentContext on BuildContext {
  Color get accent => Theme.of(this).colorScheme.primary;
  Color get accentDeep => Theme.of(this).colorScheme.onSecondary;
  Color get accentSoft => Theme.of(this).colorScheme.secondary;
}
