import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

class FieldnotePage extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const FieldnotePage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.pageHorizontal,
      AppSpacing.pageVertical,
      AppSpacing.pageHorizontal,
      AppSpacing.xl,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.canvas,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppMetrics.contentMaxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class FieldnoteEyebrow extends StatelessWidget {
  final String text;
  final String? number;

  const FieldnoteEyebrow(this.text, {super.key, this.number});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3,
          height: 17,
          decoration: BoxDecoration(
            color: AppColors.cobalt,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        if (number != null) ...[
          Text(number!, style: AppTypography.labelSmall.copyWith(color: AppColors.cobalt)),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.inkSoft,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class FieldnoteHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? subtitle;
  final String? number;
  final Widget? trailing;

  const FieldnoteHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.number,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldnoteEyebrow(eyebrow, number: number),
              const SizedBox(height: AppSpacing.sm),
              Text(title, style: AppTypography.displaySmall.copyWith(color: AppColors.ink)),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle!, style: AppTypography.bodyMedium.copyWith(color: AppColors.inkSoft)),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

class FieldnotePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;
  final bool outlined;

  const FieldnotePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.cardPadding),
    this.background = AppColors.surface,
    this.outlined = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: outlined ? Border.all(color: AppColors.border) : null,
        boxShadow: const [AppShadows.panel],
      ),
      child: child,
    );
  }
}

class FieldnoteSectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const FieldnoteSectionTitle({super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: AppTypography.titleLarge.copyWith(color: AppColors.ink)),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(action!, style: AppTypography.labelMedium.copyWith(color: AppColors.cobaltDeep)),
          ),
      ],
    );
  }
}

class FieldnotePill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  const FieldnotePill({
    super.key,
    required this.label,
    this.background = AppColors.cobaltWash,
    this.foreground = AppColors.cobaltDeep,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadii.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              softWrap: true,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class FieldnoteAction extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool expanded;
  final bool secondary;

  const FieldnoteAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expanded = true,
    this.secondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      height: AppMetrics.buttonHeightLarge,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary ? AppColors.surface : AppColors.cobalt,
          foregroundColor: secondary ? AppColors.ink : AppColors.white,
          side: secondary ? const BorderSide(color: AppColors.border) : null,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(child: Text(label, style: AppTypography.labelLarge, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class FieldnoteArtwork extends StatelessWidget {
  final IconData icon;
  final String label;
  final double size;

  const FieldnoteArtwork({
    super.key,
    required this.icon,
    required this.label,
    this.size = 168,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: label,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(size * 0.28),
              ),
              child: SizedBox(width: size * 0.88, height: size * 0.88),
            ),
            Positioned(
              top: size * 0.06,
              right: size * 0.03,
              child: Container(
                width: size * 0.25,
                height: size * 0.25,
                decoration: const BoxDecoration(color: AppColors.citron, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              bottom: size * 0.12,
              left: size * 0.02,
              child: Container(
                width: size * 0.19,
                height: size * 0.19,
                decoration: const BoxDecoration(color: AppColors.cobaltWash, shape: BoxShape.circle),
              ),
            ),
            Container(
              width: size * 0.52,
              height: size * 0.52,
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: size * 0.28, color: AppColors.cobalt),
            ),
          ],
        ),
      ),
    );
  }
}

class PetIllustration extends StatelessWidget {
  final String imagePath;
  final String label;
  final double size;

  const PetIllustration({
    super.key,
    required this.imagePath,
    required this.label,
    this.size = AppMetrics.petArtworkSize,
  });

  @override
  Widget build(BuildContext context) {
    final path = imagePath.toLowerCase();
    final icon = path.contains('parrot')
        ? Icons.flutter_dash
        : Icons.pets_rounded;
    return Semantics(
      image: true,
      label: '$label illustration',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: size * 0.1,
              right: size * 0.1,
              child: Container(
                width: size * 0.23,
                height: size * 0.23,
                decoration: const BoxDecoration(color: AppColors.citron, shape: BoxShape.circle),
              ),
            ),
            Icon(icon, color: AppColors.cobalt, size: size * 0.52),
          ],
        ),
      ),
    );
  }
}
