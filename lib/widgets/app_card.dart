import 'dart:ui' show Radius;
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Shared low-elevation surface for dashboard panels, cards, and forms.
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final BorderRadiusGeometry borderRadius;
  final bool selected;
  final bool showBorder;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.backgroundColor,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppRadii.card),
    ),
    this.selected = false,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? AppColors.primary
        : AppColors.border;

    return Material(
      color: backgroundColor ?? AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(
          color: showBorder ? borderColor : AppColors.transparent,
          width: selected
              ? AppMetrics.borderWidthSelected
              : AppMetrics.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius.resolve(Directionality.of(context)),
        splashColor: AppColors.primaryContainer,
        highlightColor: AppColors.transparent,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
