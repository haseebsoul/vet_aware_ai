import 'package:flutter/material.dart';

/// Bundled, SIL OFL-licensed typography. Interface text uses Manrope;
/// editorial headings use DM Serif Display. Font files are in assets/fonts.
abstract final class AppTypography {
  static const String interfaceFamily = 'Manrope';
  static const String editorialFamily = 'DM Serif Display';

  static TextStyle get displayLarge => const TextStyle(
        fontFamily: editorialFamily,
        fontSize: 40,
        height: 1.08,
        letterSpacing: -0.8,
      );
  static TextStyle get displayMedium => const TextStyle(
        fontFamily: editorialFamily,
        fontSize: 34,
        height: 1.12,
        letterSpacing: -0.6,
      );
  static TextStyle get displaySmall => const TextStyle(
        fontFamily: editorialFamily,
        fontSize: 29,
        height: 1.16,
        letterSpacing: -0.4,
      );
  static TextStyle get headlineLarge => const TextStyle(
        fontFamily: editorialFamily,
        fontSize: 25,
        height: 1.2,
      );
  static TextStyle get headlineMedium => const TextStyle(
        fontFamily: editorialFamily,
        fontSize: 22,
        height: 1.24,
      );
  static TextStyle get titleLarge => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        height: 1.35,
      );
  static TextStyle get titleMedium => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.4,
      );
  static TextStyle get titleSmall => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1.4,
      );
  static TextStyle get bodyLarge => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 16,
        height: 1.55,
      );
  static TextStyle get bodyMedium => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 14,
        height: 1.5,
      );
  static TextStyle get bodySmall => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 12,
        height: 1.45,
      );
  static TextStyle get labelLarge => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 14,
        fontWeight: FontWeight.w800,
        height: 1.25,
      );
  static TextStyle get labelMedium => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.25,
      );
  static TextStyle get labelSmall => const TextStyle(
        fontFamily: interfaceFamily,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: 0.15,
      );

  static const TextTheme textTheme = TextTheme(
    displayLarge: displayLarge,
    displayMedium: displayMedium,
    displaySmall: displaySmall,
    headlineLarge: headlineLarge,
    headlineMedium: headlineMedium,
    titleLarge: titleLarge,
    titleMedium: titleMedium,
    titleSmall: titleSmall,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    bodySmall: bodySmall,
    labelLarge: labelLarge,
    labelMedium: labelMedium,
    labelSmall: labelSmall,
  );
}
