import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'fieldnote_widgets.dart';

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
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  Timer? _delayTimer;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    if (widget.animationDelay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.animationDelay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Hero(
                      tag: 'pet-${widget.name}',
                      child: SizedBox(
                        width: double.infinity,
                        height: 116,
                        child: Center(
                          child: PetIllustration(
                            imagePath: widget.imagePath,
                            label: widget.name,
                            size: 108,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Semantics(
                        button: true,
                        label: _isFavorite
                            ? 'Remove ${widget.name} from favourites'
                            : 'Add ${widget.name} to favourites',
                        child: IconButton(
                          constraints: const BoxConstraints(
                            minWidth: AppMetrics.touchTargetMinimum,
                            minHeight: AppMetrics.touchTargetMinimum,
                          ),
                          onPressed: () {
                            setState(() => _isFavorite = !_isFavorite);
                          },
                          icon: Icon(
                            _isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: _isFavorite
                                ? AppColors.danger
                                : AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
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
                  '${widget.breed} · ${widget.age} ${widget.age == 1 ? 'year' : 'years'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FieldnotePill(
                  label: widget.isVaccinated ? 'Vaccinated' : 'Needs review',
                  background: widget.isVaccinated
                      ? AppColors.successWash
                      : AppColors.warningWash,
                  foreground: widget.isVaccinated
                      ? AppColors.success
                      : AppColors.warning,
                  icon: widget.isVaccinated
                      ? Icons.verified_rounded
                      : Icons.schedule_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
