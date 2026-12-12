import 'package:flutter/material.dart';

// VetAware's shared light design system.
// Keep product surfaces warm and readable; use emerald only for key actions.
class AppTheme {
  // Core palette: botanical emerald, oat paper and muted sage.
  static const Color oat = Color(0xFFF6F3EA);
  static const Color paper = Color(0xFFFFFEFA);
  static const Color forest = Color(0xFF183B2D);
  static const Color emerald = Color(0xFF216B4C);
  static const Color emeraldDeep = Color(0xFF174F39);
  static const Color sage = Color(0xFFE7F0E8);
  static const Color sageBorder = Color(0xFFC7D9CC);
  static const Color muted = Color(0xFF748078);
  static const Color border = Color(0xFFE3E8E0);
  static const Color honey = Color(0xFFB9833D);
  static const Color honeySoft = Color(0xFFFAF1DD);
  static const Color clay = Color(0xFFB66E55);
  static const Color claySoft = Color(0xFFF6EAE3);
  static const Color blueGreen = Color(0xFF58766D);
  static const Color blueGreenSoft = Color(0xFFE8EFEC);

  // Compatibility names used by existing screen widgets.
  static const Color black = forest;
  static const Color surface = paper;
  static const Color teal = emerald;
  static const Color softText = muted;
  static const Color mint = sage;
  static const Color bodyText = forest;
  static const Color lightBackground = oat;
  static const Color lightSurface = paper;
  static const Color darkText = forest;
  static const Color greyText = muted;
  static const Color lightBorder = border;

  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: Brightness.light,
    ).copyWith(
      primary: emerald,
      onPrimary: Colors.white,
      secondary: sage,
      onSecondary: forest,
      tertiary: honey,
      surface: paper,
      onSurface: forest,
      outline: border,
      error: clay,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: oat,
      canvasColor: oat,
      cardColor: paper,
      dividerColor: border,
      appBarTheme: const AppBarTheme(
        backgroundColor: oat,
        foregroundColor: forest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: forest,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: forest,
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.0,
          height: 1.12,
        ),
        headlineMedium: TextStyle(
          color: forest,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          height: 1.15,
        ),
        titleLarge: TextStyle(
          color: forest,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        bodyLarge: TextStyle(
          color: forest,
          fontSize: 15,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: muted,
          fontSize: 13,
          height: 1.45,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: emerald,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: emerald,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: sageBorder),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        hintStyle: const TextStyle(color: muted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: emerald, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: clay),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: clay, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: emeraldDeep,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: oat,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
      ),
    );
  }

  // Kept for compatibility with older callers; VetAware stays light throughout.
  static ThemeData get darkTheme => lightTheme;
}
