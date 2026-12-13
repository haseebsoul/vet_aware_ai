import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Manrope is used for interface text; DM Serif Display is reserved for
/// editorial titles.
abstract final class AppTypography {
  static TextStyle get displayLarge => GoogleFonts.dmSerifDisplay(
        fontSize: 40,
        height: 1.08,
        letterSpacing: -0.8,
      );
  static TextStyle get displayMedium => GoogleFonts.dmSerifDisplay(
        fontSize: 34,
        height: 1.12,
        letterSpacing: -0.6,
      );
  static TextStyle get displaySmall => GoogleFonts.dmSerifDisplay(
        fontSize: 29,
        height: 1.16,
        letterSpacing: -0.4,
      );
  static TextStyle get headlineLarge => GoogleFonts.dmSerifDisplay(
        fontSize: 25,
        height: 1.2,
      );
  static TextStyle get headlineMedium => GoogleFonts.dmSerifDisplay(
        fontSize: 22,
        height: 1.24,
      );
  static TextStyle get titleLarge => GoogleFonts.manrope(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        height: 1.35,
      );
  static TextStyle get titleMedium => GoogleFonts.manrope(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.4,
      );
  static TextStyle get titleSmall => GoogleFonts.manrope(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1.4,
      );
  static TextStyle get bodyLarge => GoogleFonts.manrope(
        fontSize: 16,
        height: 1.55,
      );
  static TextStyle get bodyMedium => GoogleFonts.manrope(
        fontSize: 14,
        height: 1.5,
      );
  static TextStyle get bodySmall => GoogleFonts.manrope(
        fontSize: 12,
        height: 1.45,
      );
  static TextStyle get labelLarge => GoogleFonts.manrope(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        height: 1.25,
      );
  static TextStyle get labelMedium => GoogleFonts.manrope(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.25,
      );
  static TextStyle get labelSmall => GoogleFonts.manrope(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: 0.15,
      );

  static TextTheme get textTheme => TextTheme(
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
