import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// VetAware logo: a cat and a dog facing each other inside a heart
/// formed by a stethoscope tube (original artwork, sage/burgundy).
/// Source: assets/icon/vetaware_icon.svg, rendered to
/// assets/icon/vetaware_logo.png. The same artwork is the app icon
/// and browser favicon.
class VetAwareBrandMark extends StatelessWidget {
  final double size;
  const VetAwareBrandMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'VetAware',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF713C4D).withValues(alpha: 0.18),
              blurRadius: size * 0.24,
              offset: Offset(0, size * 0.06),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.28),
          child: Image.asset(
            'assets/icon/vetaware_logo.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

/// Logo plus "VetAware" wordmark, used in dashboard headers.
class VetAwareLogoLockup extends StatelessWidget {
  final double size;
  const VetAwareLogoLockup({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        VetAwareBrandMark(size: size),
        const SizedBox(width: 9),
        Text(
          'VetAware',
          style: TextStyle(
            fontSize: size * 0.46,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: context.palette.ink,
          ),
        ),
      ],
    );
  }
}
