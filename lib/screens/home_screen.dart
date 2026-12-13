import 'dart:ui' show Radius;
import 'package:flutter/material.dart';

import '../data/dummy_pets.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_header.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onViewAllPets;

  const HomeScreen({super.key, this.onViewAllPets});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppMetrics.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _dashboardHeader(),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: AppSectionHeader(
                      eyebrow: 'YOUR COMPANIONS',
                      title: 'Your Pet Today',
                      subtitle: 'A quick look at the care that matters.',
                      trailing: TextButton(
                        onPressed: onViewAllPets,
                        child: const Text('View all'),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: _featuredPet(context),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: const AppSectionHeader(
                      eyebrow: 'YOUR CARE NETWORK',
                      title: 'Recommended vet',
                      subtitle: 'A suggested clinic for your next visit.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: _recommendedVet(),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: AppSectionHeader(
                      eyebrow: 'ALL TOGETHER',
                      title: 'My Pets',
                      trailing: TextButton(
                        onPressed: onViewAllPets,
                        child: const Text('View all'),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: Column(
                      children: [
                        _PetRow(
                          image: 'assets/images/bella_dog.jpg',
                          name: 'Bella',
                          breed: 'Labrador',
                          age: '3 yrs',
                          health: 'Healthy',
                          healthColor: AppColors.success,
                          onTap: () => _openPetProfile(context, 'Bella'),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _PetRow(
                          image: 'assets/images/luna_cat.jpg',
                          name: 'Luna',
                          breed: 'Persian Cat',
                          age: '2 yrs',
                          health: 'Healthy',
                          healthColor: AppColors.success,
                          onTap: () => _openPetProfile(context, 'Luna'),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _PetRow(
                          image: 'assets/images/max_dog.jpg',
                          name: 'Max',
                          breed: 'German Shepherd',
                          age: '5 yrs',
                          health: 'Due soon',
                          healthColor: AppColors.warning,
                          onTap: () => _openPetProfile(context, 'Max'),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _PetRow(
                          image: 'assets/images/coco_parrot.jpg',
                          name: 'Coco',
                          breed: 'Parrot',
                          age: '1 yr',
                          health: 'Due soon',
                          healthColor: AppColors.warning,
                          onTap: () => _openPetProfile(context, 'Coco'),
                        ),
                      ],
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

  Widget _dashboardHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primaryStrong,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppRadii.xl),
          bottomRight: Radius.circular(AppRadii.xl),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Morning, Haseeb 👋',
                      style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      "How's the little pal doing today?",
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: AppMetrics.avatarMedium,
                height: AppMetrics.avatarMedium,
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(
                    color: AppColors.onPrimary.withValues(alpha: 0.24),
                  ),
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: Image.asset(
                  'assets/images/user_avatar.png',
                  width: AppMetrics.avatarMedium,
                  height: AppMetrics.avatarMedium,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Row(
            children: const [
              _DashboardStat(value: '5', label: 'Pets'),
              _DashboardStat(value: '4', label: 'Vaccines'),
              _DashboardStat(value: '2', label: 'Upcoming'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _featuredPet(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  child: Image.asset(
                    'assets/images/luna_cat.jpg',
                    width: AppMetrics.avatarLarge,
                    height: AppMetrics.avatarLarge,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Luna',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Persian Cat · Female · 2 yrs',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _statusPill(
                        icon: Icons.verified_rounded,
                        label: 'All healthy',
                        color: AppColors.success,
                        background: AppColors.successContainer,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Open Luna profile',
                  onPressed: () => _openPetProfile(context, 'Luna'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: AppMetrics.borderWidth),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Vaccination progress',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '3 / 4 done',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: const LinearProgressIndicator(
                    value: 0.75,
                    minHeight: AppSpacing.xs,
                    backgroundColor: AppColors.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation(AppColors.success),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.warningContainer,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NEXT · BOOSTER VACCINE',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.warning,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              '24 Aug · Fri 13:00',
                              style: AppTypography.titleSmall.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text('Remind me'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _recommendedVet() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppMetrics.avatarLarge,
                height: AppMetrics.avatarLarge,
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.secondary,
                  size: AppMetrics.iconLarge,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. Stephanie Dollores',
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Feline Specialist · 10+ yrs',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _statusPill(
                icon: Icons.star_rounded,
                label: '4.9',
                color: AppColors.warning,
                background: AppColors.warningContainer,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: const [
              _VetTag(label: 'Vaccines'),
              _VetTag(label: 'Nutrition'),
              _VetTag(label: 'Behavior'),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.iconMuted,
                size: AppMetrics.iconSmall,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'VetAware Clinic · 2.3 km',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                color: AppColors.iconMuted,
                size: AppMetrics.iconSmall,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Available Today · 12:00 – 20:00',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.calendar_today_outlined),
              label: const Text('Book appointment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill({
    required IconData icon,
    required String label,
    required Color color,
    required Color background,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: AppMetrics.iconSmall),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }

  void _openPetProfile(BuildContext context, String petName) {
    final matchingPets = petCollection.where((pet) => pet.name == petName);

    if (matchingPets.isEmpty) {
      onViewAllPets?.call();
      return;
    }

    Navigator.pushNamed(
      context,
      '/pet-profile',
      arguments: matchingPets.first,
    );
  }
}

class _DashboardStat extends StatelessWidget {
  final String value;
  final String label;

  const _DashboardStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.onPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.onPrimary.withValues(alpha: 0.76),
            ),
          ),
        ],
      ),
    );
  }
}

class _VetTag extends StatelessWidget {
  final String label;

  const _VetTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.secondary,
          ),
        ),
      ),
    );
  }
}

class _PetRow extends StatelessWidget {
  final String image;
  final String name;
  final String breed;
  final String age;
  final String health;
  final Color healthColor;
  final VoidCallback? onTap;

  const _PetRow({
    required this.image,
    required this.name,
    required this.breed,
    required this.age,
    required this.health,
    required this.healthColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: Image.asset(
                  image,
                  width: AppMetrics.petCardImageSize,
                  height: AppMetrics.petCardImageSize,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '$breed · $age',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: AppSpacing.xxs,
                          height: AppSpacing.xxs,
                          decoration: BoxDecoration(
                            color: healthColor,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          health,
                          style: AppTypography.labelSmall.copyWith(
                            color: healthColor,
                          ),
                        ),
                      ],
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
      ),
    );
  }
}
