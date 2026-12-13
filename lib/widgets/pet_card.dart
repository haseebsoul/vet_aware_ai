import 'dart:ui' show Offset;
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';

/// Pet summary card.
///
/// The public constructor, Hero tag, favourite interaction, and tap callback
/// remain compatible with MyPetsScreen and the pet-detail transition.
class PetCard extends StatefulWidget {
  final String name;
  final String breed;
  final int age;
  final String imagePath;
  final bool isVaccinated;
  final VoidCallback? onTap;
  final Duration animationDelay;

  const PetCard({
    super.key,
    required this.name,
    required this.breed,
    required this.age,
    required this.imagePath,
    required this.isVaccinated,
    this.onTap,
    this.animationDelay = Duration.zero,
  });

  @override
  State<PetCard> createState() => _PetCardState();
}

class _PetCardState extends State<PetCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _isFavorite = false;
  bool _entranceStarted = false;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: AppMotion.entrance,
      animationBehavior: AnimationBehavior.normal,
    );

    final entranceCurve = CurvedAnimation(
      parent: _entranceController,
      curve: AppMotion.standardCurve,
    );

    _fadeAnimation = entranceCurve;
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, AppMotion.cardEntranceOffset),
      end: Offset.zero,
    ).animate(entranceCurve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_entranceStarted) {
      return;
    }
    _entranceStarted = true;

    if (AppMotion.shouldReduceMotion(context)) {
      _entranceController.value = 1;
      return;
    }

    if (widget.animationDelay == Duration.zero) {
      _entranceController.forward();
      return;
    }

    Future<void>.delayed(widget.animationDelay, () {
      if (mounted) {
        _entranceController.forward();
      }
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: _buildCard(context),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    return AppCard(
      onTap: widget.onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Hero(
            tag: 'pet-${widget.name}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: Image.asset(
                widget.imagePath,
                width: AppMetrics.petCardImageSize,
                height: AppMetrics.petCardImageSize,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: AppMetrics.petCardImageSize,
                    height: AppMetrics.petCardImageSize,
                    color: AppColors.surfaceVariant,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.pets_rounded,
                      color: AppColors.primary,
                      size: AppMetrics.iconLarge,
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${widget.breed}  •  ${widget.age} '
                  '${widget.age == 1 ? 'year' : 'years'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _vaccinationBadge(),
              ],
            ),
          ),
          IconButton(
            tooltip: _isFavorite
                ? 'Remove from favourites'
                : 'Add to favourites',
            onPressed: () {
              setState(() {
                _isFavorite = !_isFavorite;
              });
            },
            constraints: const BoxConstraints(
              minWidth: AppMetrics.touchTargetMinimum,
              minHeight: AppMetrics.touchTargetMinimum,
            ),
            padding: EdgeInsets.zero,
            icon: AnimatedScale(
              scale: _isFavorite ? AppMotion.favoritePressedScale : 1,
              duration: AppMotion.duration(context, AppMotion.fast),
              curve: Curves.easeOut,
              child: AnimatedSwitcher(
                duration: AppMotion.duration(context, AppMotion.fast),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                  );
                },
                child: Icon(
                  _isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  key: ValueKey(_isFavorite),
                  color: _isFavorite ? AppColors.accent : AppColors.iconMuted,
                  size: AppMetrics.iconDefault,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vaccinationBadge() {
    final statusColor = widget.isVaccinated
        ? AppColors.success
        : AppColors.warning;
    final backgroundColor = widget.isVaccinated
        ? AppColors.successContainer
        : AppColors.warningContainer;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.isVaccinated
                  ? Icons.verified_rounded
                  : Icons.warning_amber_rounded,
              size: AppMetrics.iconSmall,
              color: statusColor,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              widget.isVaccinated ? 'Vaccinated' : 'Not vaccinated',
              style: AppTypography.labelSmall.copyWith(
                color: statusColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
