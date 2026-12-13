import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_header.dart';

class CheckScreen extends StatelessWidget {
  const CheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.display,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Health Check',
                    style: AppTypography.displaySmall.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'A few details can help you prepare for a vet conversation.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CHECK-IN 01 / 03',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Text(
                              '33%',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          child: const LinearProgressIndicator(
                            value: 0.33,
                            minHeight: AppSpacing.xs,
                            backgroundColor: AppColors.surfaceVariant,
                            valueColor: AlwaysStoppedAnimation(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  AppSectionHeader(
                    eyebrow: 'FIRST',
                    title: 'Who needs a check?',
                    subtitle: 'Choose the companion you are concerned about.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: AppMetrics.avatarLarge + AppSpacing.xxl,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: const [
                        _PetSelector(
                          name: 'Luna',
                          image: 'assets/images/luna_cat.jpg',
                          selected: true,
                        ),
                        _PetSelector(
                          name: 'Bella',
                          image: 'assets/images/bella_dog.jpg',
                          selected: false,
                        ),
                        _PetSelector(
                          name: 'Max',
                          image: 'assets/images/max_dog.jpg',
                          selected: false,
                        ),
                        _PetSelector(
                          name: 'Coco',
                          image: 'assets/images/coco_parrot.jpg',
                          selected: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  AppSectionHeader(
                    eyebrow: 'SECOND',
                    title: 'What have you noticed?',
                    subtitle: 'Select any signs that describe what is happening.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Column(
                    children: [
                      _SymptomOption(
                        icon: Icons.restaurant_outlined,
                        title: 'Stomach or appetite changes',
                        subtitle: 'Vomiting, diarrhea, or reduced appetite',
                        color: AppColors.warning,
                        background: AppColors.warningContainer,
                        selected: false,
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _SymptomOption(
                        icon: Icons.visibility_outlined,
                        title: 'Eye, ear, or mouth concerns',
                        subtitle: 'Discharge, redness, or swelling',
                        color: AppColors.info,
                        background: AppColors.infoContainer,
                        selected: false,
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _SymptomOption(
                        icon: Icons.air_rounded,
                        title: 'Breathing or coughing',
                        subtitle: 'Wheezing, coughing, or unusual breathing',
                        color: AppColors.primary,
                        background: AppColors.primaryContainer,
                        selected: true,
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _SymptomOption(
                        icon: Icons.spa_outlined,
                        title: 'Skin or coat changes',
                        subtitle: 'Rashes, itching, lumps, or hair loss',
                        color: AppColors.accent,
                        background: AppColors.accentContainer,
                        selected: false,
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _SymptomOption(
                        icon: Icons.psychology_alt_outlined,
                        title: 'Behaviour changes',
                        subtitle: 'Low energy, anxiety, or unusual behaviour',
                        color: AppColors.secondary,
                        background: AppColors.secondaryContainer,
                        selected: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.section),
                  AppSectionHeader(
                    eyebrow: 'THIRD',
                    title: 'When did it begin?',
                    subtitle: 'Choose the closest estimate.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _DurationChoice(label: 'Today'),
                      _DurationChoice(label: '1–3 days', selected: true),
                      _DurationChoice(label: 'About a week'),
                      _DurationChoice(label: 'More than 2 weeks'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.section),
                  AppSectionHeader(
                    title: 'Add a photo',
                    subtitle: 'A photo can be useful context for your veterinarian.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Row(
                      children: [
                        Container(
                          width: AppMetrics.avatarLarge,
                          height: AppMetrics.avatarLarge,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: const Icon(
                            Icons.add_a_photo_outlined,
                            color: AppColors.primary,
                            size: AppMetrics.iconLarge,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Upload a photo',
                                style: AppTypography.titleSmall.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'Optional · Add a clear image of the area.',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.iconMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PetSelector extends StatelessWidget {
  final String image;
  final String name;
  final bool selected;

  const _PetSelector({
    required this.image,
    required this.name,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppMetrics.avatarLarge * 1.15,
      margin: const EdgeInsets.only(right: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryContainer : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected
              ? AppMetrics.borderWidthSelected
              : AppMetrics.borderWidth,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipOval(
            child: Image.asset(
              image,
              width: AppMetrics.avatarMedium,
              height: AppMetrics.avatarMedium,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}


/// Presentational symptom row used by the Health Check screen.
class _SymptomOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color background;
  final bool selected;

  const _SymptomOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      selected: selected,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: AppMetrics.avatarMedium,
            height: AppMetrics.avatarMedium,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: color,
              size: AppMetrics.iconDefault,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.circle_outlined,
            color: selected ? AppColors.primary : AppColors.iconMuted,
            size: AppMetrics.iconDefault,
          ),
        ],
      ),
    );
  }
}

/// Static duration pill; selection styling is driven by the existing screen
/// configuration and does not change the Health Check flow.
class _DurationChoice extends StatelessWidget {
  final String label;
  final bool selected;

  const _DurationChoice({
    required this.label,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryContainer : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: selected ? AppColors.primaryStrong : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
