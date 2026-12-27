import 'package:material_ui/material_ui.dart';

import '../design_system/motion.dart';
import '../models/pet.dart';
import '../theme/app_theme.dart';
import 'pet_image.dart';

/// Portrait discovery card used by the Home pet rail and the My Pets
/// two-column grid: a tall, photo-dominant image with a favourite heart
/// and vaccination pill overlaid, then the name / breed / meta set
/// directly on the ivory background (no boxed card, no chip grid).
/// Hero tag is id-based so duplicate names cannot crash navigation.
class PetCard extends StatelessWidget {
  final Pet pet;
  final VoidCallback? onTap;
  final VoidCallback? onToggleFavourite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final String? heroTag;

  const PetCard({
    super.key,
    required this.pet,
    this.onTap,
    this.onToggleFavourite,
    this.onEdit,
    this.onDelete,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final status = pet.vaccinationStatus;
    final statusFg = switch (status) {
      VaccinationStatus.vaccinated => context.palette.success,
      VaccinationStatus.notVaccinated => context.palette.danger,
      VaccinationStatus.unknown => context.palette.warning,
    };
    final meta = [
      pet.species,
      '${pet.age} ${pet.age == 1 ? 'yr' : 'yrs'}',
      if (pet.weightKg != null) '${pet.weightKg!.toStringAsFixed(1)} kg',
    ].join(' · ');
    return Semantics(
      button: onTap != null,
      label: '${pet.name}, ${pet.breed}',
      child: PressScale(
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  VetHero(
                    tag: heroTag ?? pet.heroTag,
                    child: AspectRatio(
                      // Tall portrait photo: the card is mostly picture.
                      aspectRatio: 0.78,
                      child: PetImage(
                        pet: pet,
                        width: double.infinity,
                        height: double.infinity,
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _HeartButton(pet: pet, onPressed: onToggleFavourite),
                  ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusFg,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            status.label,
                            maxLines: 1,
                            style: TextStyle(
                              color: statusFg,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      pet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: context.palette.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pet.breed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: context.palette.muted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.palette.muted,
                      ),
                    ),
                    if (onEdit != null || onDelete != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (onEdit != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onEdit,
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: const Text(
                                  'Edit',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: AppTheme.fontFamily,
                                  ),
                                ),
                              ),
                            ),
                          if (onEdit != null && onDelete != null)
                            const SizedBox(width: 8),
                          if (onDelete != null)
                            IconButton(
                              tooltip: 'Delete ${pet.name}',
                              onPressed: onDelete,
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(
                                minWidth: 38,
                                minHeight: 38,
                              ),
                              padding: EdgeInsets.zero,
                              style: IconButton.styleFrom(
                                backgroundColor: context.palette.dangerSoft,
                                shape: const CircleBorder(),
                              ),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: context.palette.danger,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frosted white circular heart overlaid on the photo. When no toggle is
/// wired it only renders for an already-favourite pet, as an indicator.
class _HeartButton extends StatelessWidget {
  final Pet pet;
  final VoidCallback? onPressed;
  const _HeartButton({required this.pet, this.onPressed});

  @override
  Widget build(BuildContext context) {
    if (onPressed == null && !pet.isFavourite) return const SizedBox.shrink();
    final icon = Icon(
      pet.isFavourite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: 20,
      color: pet.isFavourite ? context.accent : context.palette.ink,
    );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        shape: BoxShape.circle,
        boxShadow: AppTheme.cardShadow,
      ),
      child: onPressed == null
          ? Padding(padding: const EdgeInsets.all(10), child: icon)
          : IconButton(
              tooltip: pet.isFavourite
                  ? 'Remove ${pet.name} from favourites'
                  : 'Add ${pet.name} to favourites',
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(9),
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              icon: icon,
              onPressed: onPressed,
            ),
    );
  }
}

/// Discovery grid: two portrait columns on phones, three/four on wider
/// screens. Intrinsic row heights, so cards never overflow regardless of
/// text scale; every card's text lines are single-line ellipsised, which
/// keeps rows visually even.
class PetGrid extends StatelessWidget {
  final List<Pet> pets;
  final Widget Function(BuildContext, Pet, int) itemBuilder;
  const PetGrid({super.key, required this.pets, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 640
            ? 3
            : 2;
        return Column(
          children: [
            for (var row = 0; row < pets.length; row += cols) ...[
              if (row > 0) const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < cols; col++) ...[
                    if (col > 0) const SizedBox(width: 14),
                    Expanded(
                      child: row + col < pets.length
                          ? ScrollReveal(
                              index: row + col,
                              child: itemBuilder(
                                context,
                                pets[row + col],
                                row + col,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
