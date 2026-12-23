import 'package:material_ui/material_ui.dart';

/// VetAware design-system tokens.
///
/// Four selectable themes. [VetThemeId.ivoryBurgundy] is the primary
/// identity; its home composition follows the pastel reference
/// (#F4F3F0 ground, lavender/mint/yellow/blue cards, charcoal pill
/// actions). The other themes re-skin the same compositions.
/// Screens should read colours from `context.palette` (or the
/// [ColorScheme]) rather than hard-coding hex values, so every theme —
/// including the dark [VetThemeId.midnight] — applies everywhere.
enum VetThemeId {
  ivoryBurgundy('Ivory Burgundy', 'Warm ivory with deep burgundy'),
  sageEarth('Sage Earth', 'Soft sage greens on warm stone'),
  butterAmber('Butter Amber', 'Buttery cream with amber warmth'),
  midnight('Midnight', 'Deep navy night theme, easy on the eyes');

  const VetThemeId(this.label, this.description);
  final String label;
  final String description;

  VetPalette get palette => VetPalettes.of(this);

  static VetThemeId fromName(String? name) => switch (name) {
    'ivoryBurgundy' ||
    'burgundy' ||
    'maroon' ||
    'lavender' => VetThemeId.ivoryBurgundy,
    'sageEarth' || 'emerald' => VetThemeId.sageEarth,
    'butterAmber' || 'yellow' || 'orange' => VetThemeId.butterAmber,
    'midnight' => VetThemeId.midnight,
    _ => VetThemeId.ivoryBurgundy,
  };
}

/// Full colour palette for one theme. Carried on [ThemeData] as a
/// [ThemeExtension] so widgets can reach tokens the [ColorScheme]
/// does not model (field fill, chip fill, soft accent, …).
@immutable
class VetPalette extends ThemeExtension<VetPalette> {
  final VetThemeId id;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color primary;
  final Color primaryDeep;
  final Color primarySoft;
  final Color accent; // secondary warmth (amber in the primary theme)
  final Color onPrimary;
  final Color ink;
  final Color muted;
  final Color border;
  final Color chipFill;
  final Color fieldFill;
  final Color danger;
  final Color dangerSoft;
  final Color warning;
  final Color warningSoft;
  final Color success;
  final Color successSoft;
  final Color star;

  // Pastel reference family (home compositions, both roles).
  final Color pastelBackground;
  final Color pastelLavender;
  final Color pastelMint;
  final Color pastelYellow;
  final Color pastelBlue;

  /// Charcoal used for black pill / circle actions and the selected
  /// floating-nav disc. [onCharcoal] is its foreground.
  final Color charcoal;
  final Color onCharcoal;

  const VetPalette({
    required this.id,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.accent,
    required this.onPrimary,
    required this.ink,
    required this.muted,
    required this.border,
    required this.chipFill,
    required this.fieldFill,
    this.danger = const Color(0xFFB3261E),
    this.dangerSoft = const Color(0xFFFBEAEA),
    this.warning = const Color(0xFF9A6206),
    this.warningSoft = const Color(0xFFFFF3D6),
    this.success = const Color(0xFF1E7A5A),
    this.successSoft = const Color(0xFFE6F2EC),
    this.star = const Color(0xFFF2A93B),
    this.pastelBackground = const Color(0xFFF4F3F0),
    this.pastelLavender = const Color(0xFFDCD1ED),
    this.pastelMint = const Color(0xFFC8DFDC),
    this.pastelYellow = const Color(0xFFF8E5A5),
    this.pastelBlue = const Color(0xFFB9C6E3),
    this.charcoal = const Color(0xFF202124),
    this.onCharcoal = Colors.white,
  });

  bool get isDark => brightness == Brightness.dark;

  @override
  VetPalette copyWith({Color? primary, Color? background}) => VetPalette(
    id: id,
    brightness: brightness,
    background: background ?? this.background,
    surface: surface,
    primary: primary ?? this.primary,
    primaryDeep: primaryDeep,
    primarySoft: primarySoft,
    accent: accent,
    onPrimary: onPrimary,
    ink: ink,
    muted: muted,
    border: border,
    chipFill: chipFill,
    fieldFill: fieldFill,
    danger: danger,
    dangerSoft: dangerSoft,
    warning: warning,
    warningSoft: warningSoft,
    success: success,
    successSoft: successSoft,
    star: star,
    pastelBackground: pastelBackground,
    pastelLavender: pastelLavender,
    pastelMint: pastelMint,
    pastelYellow: pastelYellow,
    pastelBlue: pastelBlue,
    charcoal: charcoal,
    onCharcoal: onCharcoal,
  );

  @override
  VetPalette lerp(ThemeExtension<VetPalette>? other, double t) {
    if (other is! VetPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return VetPalette(
      id: t < 0.5 ? id : other.id,
      brightness: t < 0.5 ? brightness : other.brightness,
      background: c(background, other.background),
      surface: c(surface, other.surface),
      primary: c(primary, other.primary),
      primaryDeep: c(primaryDeep, other.primaryDeep),
      primarySoft: c(primarySoft, other.primarySoft),
      accent: c(accent, other.accent),
      onPrimary: c(onPrimary, other.onPrimary),
      ink: c(ink, other.ink),
      muted: c(muted, other.muted),
      border: c(border, other.border),
      chipFill: c(chipFill, other.chipFill),
      fieldFill: c(fieldFill, other.fieldFill),
      danger: c(danger, other.danger),
      dangerSoft: c(dangerSoft, other.dangerSoft),
      warning: c(warning, other.warning),
      warningSoft: c(warningSoft, other.warningSoft),
      success: c(success, other.success),
      successSoft: c(successSoft, other.successSoft),
      star: c(star, other.star),
      pastelBackground: c(pastelBackground, other.pastelBackground),
      pastelLavender: c(pastelLavender, other.pastelLavender),
      pastelMint: c(pastelMint, other.pastelMint),
      pastelYellow: c(pastelYellow, other.pastelYellow),
      pastelBlue: c(pastelBlue, other.pastelBlue),
      charcoal: c(charcoal, other.charcoal),
      onCharcoal: c(onCharcoal, other.onCharcoal),
    );
  }
}

class VetPalettes {
  VetPalettes._();

  static const ivoryBurgundy = VetPalette(
    id: VetThemeId.ivoryBurgundy,
    brightness: Brightness.light,
    background: Color(0xFFF8F5F0),
    surface: Color(0xFFFFFEFC),
    primary: Color(0xFF781F2A),
    primaryDeep: Color(0xFF57151D),
    primarySoft: Color(0xFFF0E5E2),
    accent: Color(0xFFE8A33D),
    onPrimary: Colors.white,
    ink: Color(0xFF211D1B),
    muted: Color(0xFF817873),
    border: Color(0xFFE9E1D9),
    chipFill: Color(0xFFF1EAE3),
    fieldFill: Color(0xFFF5EFE8),
  );

  static const sageEarth = VetPalette(
    id: VetThemeId.sageEarth,
    brightness: Brightness.light,
    background: Color(0xFFF3F4EE),
    surface: Color(0xFFFCFDF9),
    primary: Color(0xFF4C6B4F),
    primaryDeep: Color(0xFF33493A),
    primarySoft: Color(0xFFE3EBDD),
    accent: Color(0xFFB07D4F),
    onPrimary: Colors.white,
    ink: Color(0xFF20241E),
    muted: Color(0xFF767C6E),
    border: Color(0xFFDEE2D2),
    chipFill: Color(0xFFE9EDE0),
    fieldFill: Color(0xFFEFF2E7),
  );

  static const butterAmber = VetPalette(
    id: VetThemeId.butterAmber,
    brightness: Brightness.light,
    background: Color(0xFFFBF6E9),
    surface: Color(0xFFFFFDF6),
    primary: Color(0xFFB26A00),
    primaryDeep: Color(0xFF7E4B00),
    primarySoft: Color(0xFFF7E8C8),
    accent: Color(0xFF781F2A),
    onPrimary: Colors.white,
    ink: Color(0xFF2A2118),
    muted: Color(0xFF8A7A63),
    border: Color(0xFFEEE0C4),
    chipFill: Color(0xFFF6ECD4),
    fieldFill: Color(0xFFF9F1DC),
  );

  static const midnight = VetPalette(
    id: VetThemeId.midnight,
    brightness: Brightness.dark,
    background: Color(0xFF10141F),
    surface: Color(0xFF1A2030),
    primary: Color(0xFFC65B6B),
    primaryDeep: Color(0xFFE08A97),
    primarySoft: Color(0xFF33202A),
    accent: Color(0xFFF2C14E),
    onPrimary: Colors.white,
    ink: Color(0xFFF2EFE9),
    muted: Color(0xFFA7ACBB),
    border: Color(0xFF2C3347),
    chipFill: Color(0xFF232A3D),
    fieldFill: Color(0xFF1E2536),
    danger: Color(0xFFF2B8B5),
    dangerSoft: Color(0xFF3A2226),
    warning: Color(0xFFF2C14E),
    warningSoft: Color(0xFF38301C),
    success: Color(0xFF7BD3AE),
    successSoft: Color(0xFF1D3329),
    pastelBackground: Color(0xFF10141F),
    pastelLavender: Color(0xFF3A3350),
    pastelMint: Color(0xFF27403E),
    pastelYellow: Color(0xFF4A3F22),
    pastelBlue: Color(0xFF2E3A55),
    charcoal: Color(0xFFF2EFE9),
    onCharcoal: Color(0xFF202124),
  );

  static VetPalette of(VetThemeId id) => switch (id) {
    VetThemeId.ivoryBurgundy => ivoryBurgundy,
    VetThemeId.sageEarth => sageEarth,
    VetThemeId.butterAmber => butterAmber,
    VetThemeId.midnight => midnight,
  };
}

/// Spacing / radius / type scale shared by every composition.
class VetTokens {
  VetTokens._();
  static const double screenPadding = 20;
  static const double sectionGap = 28;
  static const double radiusCard = 24;
  static const double radiusPhoto = 16;
  static const double radiusField = 999; // pill fields (Tasker reference)
  static const double radiusPill = 999;
  static const String fontFamily = 'Manrope';
}

extension VetPaletteContext on BuildContext {
  /// Active theme palette; falls back to the primary theme in bare
  /// widget tests that pump without [AppTheme].
  VetPalette get palette =>
      Theme.of(this).extension<VetPalette>() ?? VetPalettes.ivoryBurgundy;
}
