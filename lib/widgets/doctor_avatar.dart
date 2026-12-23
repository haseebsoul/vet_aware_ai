import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Illustrative veterinary avatar for doctors who have no real photo
/// on VetAware — above all the unclaimed public-directory profiles.
///
/// This is deliberately *artwork*, never a fake photograph of a real
/// person: a generated paw-and-cross emblem over a deterministic
/// gradient (seeded by the doctor's id/name, so each profile keeps its
/// own colours) with the doctor's initials. Callers must keep the
/// "Illustrative avatar" labelling next to it so nobody mistakes it
/// for the doctor's actual likeness.
class IllustrativeVetAvatar extends StatelessWidget {
  /// Stable seed (doctor id, falling back to name) for the palette.
  final String seed;
  final String initials;
  final double size;

  /// Corner radius; defaults to a squircle proportional to [size].
  final double? radius;

  const IllustrativeVetAvatar({
    super.key,
    required this.seed,
    required this.initials,
    this.size = 64,
    this.radius,
  });

  /// Deterministic palette index for [seed] — exposed for tests.
  static int paletteIndexFor(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash % palettes.length;
  }

  /// (deep, bright, soft) gradient triples, warm/editorial to sit with
  /// the ivory-burgundy identity while telling profiles apart.
  static const List<(Color, Color, Color)> palettes = [
    (Color(0xFF781F2A), Color(0xFFB84A5A), Color(0xFFF0E5E2)), // burgundy
    (Color(0xFF1E7A5A), Color(0xFF3FA37E), Color(0xFFE6F2EC)), // sage green
    (Color(0xFF9A6206), Color(0xFFD99A2B), Color(0xFFFFF3D6)), // amber
    (Color(0xFF31556E), Color(0xFF5B87A6), Color(0xFFE3EDF4)), // slate blue
    (Color(0xFF6D5BD0), Color(0xFF9687E0), Color(0xFFEFEBFC)), // lavender
    (Color(0xFF9C4A1A), Color(0xFFC97B3D), Color(0xFFF7E8DA)), // terracotta
    (Color(0xFF14666B), Color(0xFF3E969C), Color(0xFFDFF1F1)), // teal
    (Color(0xFF8A2D5B), Color(0xFFB85C8C), Color(0xFFF7E3EE)), // plum
  ];

  @override
  Widget build(BuildContext context) {
    final palette = palettes[paletteIndexFor(seed)];
    final r = radius ?? size * 0.32;
    return Semantics(
      label: 'Illustrative avatar for $initials',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.$2, palette.$1],
          ),
          boxShadow: [
            BoxShadow(
              color: palette.$1.withValues(alpha: 0.28),
              blurRadius: size * 0.18,
              offset: Offset(0, size * 0.07),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r),
          child: CustomPaint(
            painter: _VetEmblemPainter(palette: palette, initials: initials),
          ),
        ),
      ),
    );
  }
}

/// Paints soft rings, a paw print, a medical cross and the initials.
class _VetEmblemPainter extends CustomPainter {
  final (Color, Color, Color) palette;
  final String initials;

  const _VetEmblemPainter({required this.palette, required this.initials});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final soft = Paint()..color = Colors.white.withValues(alpha: 0.14);
    // Decorative rings drifting off the top-right / bottom-left.
    canvas.drawCircle(Offset(w * 0.92, h * 0.06), w * 0.42, soft);
    canvas.drawCircle(
      Offset(w * 0.04, h * 0.98),
      w * 0.34,
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );
    // Paw print, upper area.
    final paw = Paint()..color = Colors.white.withValues(alpha: 0.92);
    final cx = w * 0.5;
    final cy = h * 0.40;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + h * 0.075),
        width: w * 0.34,
        height: h * 0.27,
      ),
      paw,
    );
    for (final (dx, dy, s) in [
      (-0.20, -0.10, 0.115),
      (-0.07, -0.17, 0.125),
      (0.07, -0.17, 0.125),
      (0.20, -0.10, 0.115),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + w * dx, cy + h * dy),
          width: w * s,
          height: h * s * 1.25,
        ),
        paw,
      );
    }
    // Medical cross badge, bottom-right of the paw.
    final badgeC = Offset(w * 0.74, h * 0.66);
    canvas.drawCircle(badgeC, w * 0.145, Paint()..color = palette.$3);
    final cross = Paint()..color = palette.$1;
    final arm = w * 0.045;
    final len = w * 0.085;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: badgeC, width: arm * 2, height: len * 2),
        Radius.circular(arm * 0.6),
      ),
      cross,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: badgeC, width: len * 2, height: arm * 2),
        Radius.circular(arm * 0.6),
      ),
      cross,
    );
    // Initials along the bottom.
    final painter = TextPainter(
      text: TextSpan(
        text: initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: math.max(10, w * 0.21),
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset((w - painter.width) / 2, h * 0.80 - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_VetEmblemPainter old) =>
      old.palette != palette || old.initials != initials;
}

/// Avatar for a registered VetAware doctor: their own uploaded photo
/// when they have set one, otherwise the illustrative emblem (never a
/// stock/fake photo). Cross-fades when the photo changes.
class DoctorPhotoAvatar extends StatelessWidget {
  final String seed;
  final String initials;
  final Uint8List? photoBytes;
  final double size;
  final double? radius;

  const DoctorPhotoAvatar({
    super.key,
    required this.seed,
    required this.initials,
    this.photoBytes,
    this.size = 64,
    this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final r = radius ?? size * 0.32;
    final bytes = photoBytes;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      child: bytes == null
          ? IllustrativeVetAvatar(
              key: const ValueKey('illustrative'),
              seed: seed,
              initials: initials,
              size: size,
              radius: radius,
            )
          : Semantics(
              key: ValueKey('photo-${bytes.length}'),
              label: 'Profile photo of $initials',
              image: true,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r),
                  boxShadow: [
                    BoxShadow(
                      color: context.palette.ink.withValues(alpha: 0.18),
                      blurRadius: size * 0.18,
                      offset: Offset(0, size * 0.07),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(r),
                  child: Image.memory(
                    bytes,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    // Corrupt bytes fall back to the emblem, not a
                    // broken-image glyph.
                    errorBuilder: (_, _, _) => IllustrativeVetAvatar(
                      seed: seed,
                      initials: initials,
                      size: size,
                      radius: radius,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Verified badge — only ever shown for admin-verified registered
/// doctors. [compact] renders just the seal for avatar overlays.
class VerifiedBadge extends StatelessWidget {
  final bool compact;
  const VerifiedBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (compact) {
      return Semantics(
        label: 'Verified doctor',
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: p.success,
            shape: BoxShape.circle,
            border: Border.all(color: p.surface, width: 2),
          ),
          child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.successSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.success.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 15, color: p.success),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'Verified on VetAware',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.success,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small neutral chip used for honest labelling ("Illustrative
/// avatar", "Not yet on VetAware", …).
class DoctorInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const DoctorInfoChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.chipFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: p.muted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
