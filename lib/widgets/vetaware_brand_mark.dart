import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// VetAware mark: paw on the selected accent, ivory badge with a plus.
class VetAwareBrandMark extends StatelessWidget {
  final double size;
  const VetAwareBrandMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    return Semantics(
      label: 'VetAware AI',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(size * 0.31),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.20),
              blurRadius: size * 0.28,
              offset: Offset(0, size * 0.07),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.pets_rounded, color: Colors.white, size: size * 0.53),
            Positioned(
              right: size * 0.06,
              bottom: size * 0.07,
              child: Container(
                width: size * 0.31,
                height: size * 0.31,
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: accent, width: size * 0.035),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: accent,
                  size: size * 0.23,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
