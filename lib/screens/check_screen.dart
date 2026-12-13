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
                        _PetChoice(
                          name: 'Luna',
                          detail: 'Persian cat',
                          image: 'assets/images/luna_cat.jpg',
                          selected: true,
                        ),
                        _PetChoice(
                          name: 'Bella',
                          detail: 'Labrador',
                          image: 'assets/images/bella_dog.jpg',
                        ),
                        _PetChoice(
                          name: 'Max',
                          detail: 'German shepherd',
                          image: 'assets/images/max_dog.jpg',
                        ),
                        _PetChoice(
                          name: 'Coco',
                          detail: 'Parrot',
                          image: 'assets/images/coco_parrot.jpg',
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

class _PetChoice extends StatelessWidget {
  final String name;
  final String detail;
  final String image;
  final bool selected;

  const _PetChoice({
    required this.name,
    required this.detail,
    required this.image,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppMetrics.avatarLarge * 1.55,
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
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Image.asset(
              image,
              width: AppMetrics.avatarMedium,
              height: AppMetrics.avatarMedium,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      selected: selected,
      child: Row(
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
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: selected ? AppColors.primary : AppColors.iconMuted,
          ),
        ],
      ),
    );
  }
}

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
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: selected ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
