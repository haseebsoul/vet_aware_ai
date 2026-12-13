import 'dart:ui' show Size;
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/welcome_bg.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.ink.withValues(alpha: 0.24),
                  AppColors.ink.withValues(alpha: 0.42),
                  AppColors.ink.withValues(alpha: 0.94),
                ],
                stops: const [0, 0.42, 1],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppMetrics.contentMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: AppMetrics.avatarMedium,
                            height: AppMetrics.avatarMedium,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(AppRadii.md),
                            ),
                            child: const Icon(
                              Icons.pets_rounded,
                              color: AppColors.primary,
                              size: AppMetrics.iconBrand,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'VetAware AI',
                                style: AppTypography.titleLarge.copyWith(
                                  color: AppColors.surface,
                                ),
                              ),
                              Text(
                                'YOUR PET CARE COMPANION',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.surface.withValues(alpha: 0.76),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: AppColors.surface.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Text(
                          'PET WELLNESS, MADE PERSONAL',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.surface,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'A healthier life\nfor every pet.',
                        style: AppTypography.displayLarge.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w800,
                          height: 1.04,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Text(
                          'Keep health details close, build better daily habits, '
                          'and feel more prepared for every visit to the vet.',
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.surface.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _WelcomeFeature(
                            icon: Icons.health_and_safety_outlined,
                            label: 'Health records',
                          ),
                          _WelcomeFeature(
                            icon: Icons.menu_book_outlined,
                            label: 'Everyday guidance',
                          ),
                          _WelcomeFeature(
                            icon: Icons.event_available_outlined,
                            label: 'Care reminders',
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(context, '/login');
                              },
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text('Get started'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.surface,
                                foregroundColor: AppColors.primaryStrong,
                                minimumSize: const Size(
                                  0,
                                  AppMetrics.buttonHeightLarge,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Thoughtful care, one day at a time.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.76),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeFeature extends StatelessWidget {
  final IconData icon;
  final String label;

  const _WelcomeFeature({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: AppColors.surface.withValues(alpha: 0.24),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.surface, size: AppMetrics.iconSmall),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.surface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
