import 'package:flutter/material.dart';

/// FIELDNOTE v3 design tokens. All literal color values are centralized here.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF6F9FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFE7EFF7);
  static const Color surfaceRaised = Color(0xFFFBFDFF);
  static const Color field = Color(0xFFF2F6FA);

  static const Color ink = Color(0xFF17283C);
  static const Color inkSoft = Color(0xFF56677B);
  // Dark enough to retain WCAG AA contrast on canvas, card and field surfaces.
  static const Color inkMuted = Color(0xFF56677B);
  static const Color cobalt = Color(0xFF3563E9);
  static const Color cobaltDeep = Color(0xFF2647B8);
  static const Color cobaltWash = Color(0xFFE8EEFF);
  static const Color citron = Color(0xFFDCEB78);
  static const Color citronWash = Color(0xFFF3F7D7);

  static const Color border = Color(0xFFD8E2EC);
  static const Color borderStrong = Color(0xFFB9C9D9);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF111820);
  static const Color danger = Color(0xFFA63D4A);
  static const Color dangerWash = Color(0xFFFBEAEC);
  static const Color warning = Color(0xFF87551F);
  static const Color warningWash = Color(0xFFFFF2DF);
  static const Color success = Color(0xFF26476B);
  static const Color successWash = Color(0xFFE8EFF8);
  static const Color transparent = Color(0x00000000);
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
  static const double pageHorizontal = 20;
  static const double pageVertical = 24;
  static const double cardPadding = 18;
  static const double fieldGap = 14;
  static const double sectionGap = 28;
}

abstract final class AppRadii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double card = 24;
  static const double xl = 28;
  static const double pill = 999;
}

abstract final class AppMetrics {
  static const double buttonHeight = 52;
  static const double buttonHeightLarge = 56;
  static const double bottomNavigationHeight = 76;
  static const double dockWidth = 92;
  static const double wideBreakpoint = 840;
  static const double contentMaxWidth = 1240;
  static const double touchTargetMinimum = 48;
  static const double petArtworkSize = 116;
  static const double borderWidth = 1;
  static const double borderWidthSelected = 1.6;
}

abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration entrance = Duration(milliseconds: 320);

  static bool shouldReduceMotion(BuildContext context) {
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  static Duration duration(BuildContext context, Duration requested) {
    return shouldReduceMotion(context) ? Duration.zero : requested;
  }
}

abstract final class AppShadows {
  static const BoxShadow panel = BoxShadow(
    color: Color(0x100E2840),
    blurRadius: 22,
    offset: Offset(0, 8),
  );
  static const BoxShadow dock = BoxShadow(
    color: Color(0x180E2840),
    blurRadius: 24,
    offset: Offset(0, 8),
  );
}
