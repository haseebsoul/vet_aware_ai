import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_header.dart';
import '../widgets/bottom_nav_bar.dart';

class PetProfileScreen extends StatelessWidget {
  final Pet pet;

  const PetProfileScreen({super.key, required this.pet});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.md,
                      AppSpacing.xl,
                      AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Pet Profile',
                            style: AppTypography.titleLarge.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  child: Image.asset(
                                    pet.imagePath,
                                    width: AppMetrics.avatarSmall,
                                    height: AppMetrics.avatarSmall,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  pet.name,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: _petHero(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _infoTile(
                            label: 'AGE',
                            value: pet.age == 1
                                ? '1 year'
                                : '${pet.age} years',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _infoTile(
                            label: 'STATUS',
                            value: pet.isVaccinated
                                ? 'Vaccinated'
                                : 'Needs care',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _infoTile(
                            label: 'SPECIES',
                            value: pet.breed,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: const AppSectionHeader(
                      eyebrow: 'HEALTH RECORD',
                      title: 'Medical history',
                      subtitle: 'A quick overview of vaccination progress.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Vaccination record',
                                  style: AppTypography.titleMedium.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              _statusTag(
                                pet.isVaccinated ? 'Up to date' : 'Review needed',
                                pet.isVaccinated
                                    ? AppColors.success
                                    : AppColors.warning,
                                pet.isVaccinated
                                    ? AppColors.successContainer
                                    : AppColors.warningContainer,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            pet.isVaccinated
                                ? '2 of 3 vaccine milestones recorded'
                                : 'A vaccination review may be due',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            child: LinearProgressIndicator(
                              value: pet.isVaccinated ? 0.67 : 0.25,
                              minHeight: AppSpacing.xs,
                              backgroundColor: AppColors.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation(
                                pet.isVaccinated
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const Divider(height: AppMetrics.borderWidth),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Recorded vaccines',
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _vaccineRow(
                            name: 'Rabies vaccine',
                            date: '23 Jun 2023',
                            icon: Icons.check_rounded,
                            color: AppColors.success,
                            background: AppColors.successContainer,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _vaccineRow(
                            name: 'Core vaccine',
                            date: '12 Jun 2023',
                            icon: Icons.check_rounded,
                            color: AppColors.success,
                            background: AppColors.successContainer,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _vaccineRow(
                            name: 'Booster review',
                            date: '24 Aug · upcoming',
                            icon: Icons.schedule_rounded,
                            color: AppColors.warning,
                            background: AppColors.warningContainer,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: const AppSectionHeader(
                      eyebrow: 'PERSONALITY',
                      title: 'Pet lifestyle',
                      subtitle: 'Little details that make them unique.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: AppCard(
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: const [
                          _LifestyleTag(
                            icon: Icons.nightlight_outlined,
                            label: 'Nocturnal',
                          ),
                          _LifestyleTag(
                            icon: Icons.sports_baseball_outlined,
                            label: 'Playful',
                          ),
                          _LifestyleTag(
                            icon: Icons.self_improvement_rounded,
                            label: 'Calm',
                          ),
                          _LifestyleTag(
                            icon: Icons.volume_off_outlined,
                            label: 'Quiet',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.notes_rounded,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                'Owner notes',
                                style: AppTypography.titleMedium.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            pet.notes.trim().isNotEmpty
                                ? pet.notes
                                : '${pet.name} is a ${pet.breed.toLowerCase()} '
                                    'and an important part of your family.',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(activeIndex: 1),
    );
  }

  Widget _petHero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.xl),
      child: Stack(
        children: [
          SizedBox(
            width: double.infinity,
            height: 252,
            child: Hero(
              tag: 'pet-${pet.name}',
              child: Image.asset(
                pet.imagePath,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 124,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.ink.withValues(alpha: 0),
                    AppColors.ink.withValues(alpha: 0.88),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.lg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet.name,
                  style: AppTypography.headlineLarge.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  pet.isVaccinated
                      ? 'Care record · Vaccinated'
                      : 'Care record · Review recommended',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.84),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile({required String label, required String value}) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusTag(String label, Color color, Color background) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(color: color),
      ),
    );
  }

  Widget _vaccineRow({
    required String name,
    required String date,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Row(
      children: [
        Container(
          width: AppMetrics.avatarMedium,
          height: AppMetrics.avatarMedium,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Icon(icon, color: color, size: AppMetrics.iconDefault),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                date,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LifestyleTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _LifestyleTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: AppMetrics.iconSmall),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.primaryStrong,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
