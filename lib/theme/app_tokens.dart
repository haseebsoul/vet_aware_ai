import 'package:flutter/material.dart';

/// Central design tokens for VetAware AI.
///
/// Keep visual values here rather than defining colours, spacing, or radii
/// inside individual screens.
abstract final class AppColors {
  // Core surfaces: cool mineral mist and clean white.
  static const Color canvas = Color(0xFFF2F7F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFE7F0EF);
  static const Color surfaceRaised = Color(0xFFFAFCFB);
  static const Color fieldSurface = Color(0xFFF8FBFA);

  // Brand: deep tidal teal and muted sea-glass.
  static const Color primary = Color(0xFF155B5A);
  static const Color primaryStrong = Color(0xFF104747);
  static const Color primaryContainer = Color(0xFFD6E9E6);
  static const Color secondary = Color(0xFF46777B);
  static const Color secondaryContainer = Color(0xFFE0ECEB);

  // Warm accent, reserved for high-value actions and reminders.
  static const Color accent = Color(0xFFE56F55);
  static const Color accentStrong = Color(0xFFC95740);
  static const Color accentContainer = Color(0xFFFCE7E0);

  // Content.
  static const Color ink = Color(0xFF123138);
  static const Color textSecondary = Color(0xFF526D72);
  static const Color textMuted = Color(0xFF758B8E);
  static const Color iconMuted = Color(0xFF71878A);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onAccent = Color(0xFFFFFFFF);

  // Lines and interaction states.
  static const Color border = Color(0xFFC9D9D8);
  static const Color borderStrong = Color(0xFFAFC5C3);
  static const Color disabledSurface = Color(0xFFE8EFEE);
  static const Color disabledContent = Color(0xFF8FA4A4);
  static const Color transparent = Color(0x00000000);

  // Semantic states.
  static const Color success = Color(0xFF28755E);
  static const Color successContainer = Color(0xFFE2F2EB);
  static const Color warning = Color(0xFFA9661C);
  static const Color warningContainer = Color(0xFFFCEFD9);
  static const Color error = Color(0xFFB54747);
  static const Color errorContainer = Color(0xFFFBE8E6);
  static const Color info = Color(0xFF39758E);
  static const Color infoContainer = Color(0xFFE5F1F6);
}

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double section = 48;
  static const double display = 64;

  static const double pageHorizontal = 22;
  static const double pageVertical = 24;
  static const double cardPadding = 18;
  static const double fieldGap = 16;
  static const double sectionGap = 32;
}

abstract final class AppRadii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double card = 22;
  static const double xl = 26;
  static const double dialog = 28;
  static const double pill = 999;
}

abstract final class AppMetrics {
  static const double buttonHeightSmall = 44;
  static const double buttonHeight = 52;
  static const double buttonHeightLarge = 56;
  static const double bottomNavigationHeight = 80;
  static const double navigationRailWidth = 104;
  static const double navigationRailBreakpoint = 960;
  static const double navigationRailGroupAlignment = -0.35;
  static const double contentMaxWidth = 1240;
  static const double petCardImageSize = 72;
  static const double avatarSmall = 36;
  static const double avatarMedium = 48;
  static const double avatarLarge = 88;
  static const double touchTargetMinimum = 44;
  static const double borderWidth = 1;
  static const double borderWidthSelected = 1.5;
  static const double borderWidthFocused = 1.6;
  static const double iconSmall = 14;
  static const double iconMedium = 20;
  static const double iconDefault = 22;
  static const double iconLarge = 30;
  static const double iconBrand = 25;
}

abstract final class AppMotion {
  static const Duration immediate = Duration.zero;
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration entrance = Duration(milliseconds: 360);
  static const Duration slow = Duration(milliseconds: 460);

  static const double cardEntranceOffset = 0.035;
  static const double buttonPressedScale = 0.985;
  static const double favoritePressedScale = 1.12;

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeInOutCubic;

  /// True when Android's remove-animations or iOS's reduce-motion setting
  /// asks the app to simplify movement.
  static bool shouldReduceMotion(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return (media?.disableAnimations ?? false) ||
        (media?.reduceMotion ?? false);
  }

  static Duration duration(
    BuildContext context,
    Duration requested,
  ) {
    return shouldReduceMotion(context) ? Duration.zero : requested;
  }
}

abstract final class AppShadows {
  static const BoxShadow card = BoxShadow(
    color: Color(0x100F4242),
    blurRadius: 22,
    offset: Offset(0, 8),
  );

  static const BoxShadow floating = BoxShadow(
    color: Color(0x160F4242),
    blurRadius: 28,
    offset: Offset(0, 12),
  );
}
