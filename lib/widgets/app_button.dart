import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Shared Material 3 button used throughout VetAware AI.
///
/// The original public constructor is preserved. Its original visual-only
/// behavior is also retained: it does not introduce a new app action.
class AppButton extends StatelessWidget {
  final String label;

  const AppButton({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.shouldReduceMotion(context);

    return Semantics(
      button: true,
      label: label,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1, end: 1),
        duration: AppMotion.duration(context, AppMotion.fast),
        builder: (context, scale, child) {
          return Transform.scale(
            scale: reduceMotion ? 1 : scale,
            child: child,
          );
        },
        child: SizedBox(
          width: double.infinity,
          height: AppMetrics.buttonHeightLarge,
          child: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              disabledBackgroundColor: AppColors.disabledSurface,
              disabledForegroundColor: AppColors.disabledContent,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              textStyle: AppTypography.labelLarge,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
