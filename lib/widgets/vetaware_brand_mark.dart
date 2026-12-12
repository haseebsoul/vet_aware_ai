import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// A compact VetAware mark: paw care in emerald with a warm clinical accent.
class VetAwareBrandMark extends StatelessWidget {
  final double size;

  const VetAwareBrandMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.emerald,
        borderRadius: BorderRadius.circular(size * 0.31),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emerald.withValues(alpha: 0.18),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.07),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.pets_rounded,
            color: AppTheme.oat,
            size: size * 0.53,
          ),
          Positioned(
            right: size * 0.06,
            bottom: size * 0.07,
            child: Container(
              width: size * 0.31,
              height: size * 0.31,
              decoration: BoxDecoration(
                color: AppTheme.honey,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.emerald, width: size * 0.035),
              ),
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: size * 0.23,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
