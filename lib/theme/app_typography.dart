import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography scale for VetAware AI.
///
/// Manrope gives headings a recognisable, confident shape. Inter is used for
/// body copy, labels, and controls because it remains legible at small sizes.
abstract final class AppTypography {
  static const String headingFamily = 'Manrope';
  static const String bodyFamily = 'Inter';

  static TextStyle _heading(
    double size, {
    FontWeight weight = FontWeight.w700,
    double height = 1.16,
    double letterSpacing = -0.5,
  }) {
    return GoogleFonts.getFont(
      headingFamily,
      textStyle: TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      ),
    );
  }

  static TextStyle _body(
    double size, {
    FontWeight weight = FontWeight.w400,
    double height = 1.5,
    double letterSpacing = 0,
  }) {
    return GoogleFonts.getFont(
      bodyFamily,
      textStyle: TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
      ),
    );
  }

  // Display and headline scale.
  static TextStyle get displayLarge =>
      _heading(40, height: 1.08, letterSpacing: -1.3);
  static TextStyle get displayMedium =>
      _heading(34, height: 1.12, letterSpacing: -1.0);
  static TextStyle get displaySmall =>
      _heading(30, height: 1.16, letterSpacing: -0.8);
  static TextStyle get headlineLarge =>
      _heading(26, height: 1.2, letterSpacing: -0.7);
  static TextStyle get headlineMedium =>
      _heading(22, height: 1.25, letterSpacing: -0.5);
  static TextStyle get headlineSmall =>
      _heading(20, height: 1.3, letterSpacing: -0.35);

  // Title scale.
  static TextStyle get titleLarge => _heading(
        18,
        weight: FontWeight.w700,
        height: 1.35,
        letterSpacing: -0.25,
      );
  static TextStyle get titleMedium =>
      _body(16, weight: FontWeight.w600, height: 1.4);
  static TextStyle get titleSmall =>
      _body(14, weight: FontWeight.w600, height: 1.4);

  // Body scale.
  static TextStyle get bodyLarge => _body(16, height: 1.55);
  static TextStyle get bodyMedium => _body(14, height: 1.5);
  static TextStyle get bodySmall => _body(12, height: 1.45);

  // Control and metadata scale.
  static TextStyle get labelLarge =>
      _body(14, weight: FontWeight.w600, height: 1.25);
  static TextStyle get labelMedium =>
      _body(12, weight: FontWeight.w600, height: 1.25);
  static TextStyle get labelSmall => _body(
        11,
        weight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.1,
      );

  static TextTheme get textTheme => TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        displaySmall: displaySmall,
        headlineLarge: headlineLarge,
        headlineMedium: headlineMedium,
        headlineSmall: headlineSmall,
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
