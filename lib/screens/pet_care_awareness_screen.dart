import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/app_card.dart';
import '../widgets/app_section_header.dart';

class PetCareAwarenessScreen extends StatelessWidget {
  const PetCareAwarenessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.xl,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Learn',
                                style: AppTypography.displaySmall.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Reliable routines start with useful knowledge.',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Search care articles',
                          onPressed: () {},
                          icon: const Icon(Icons.search_rounded),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: _learnHero(),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    height: AppMetrics.buttonHeight,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      children: const [
                        _CategoryTag(label: 'All topics', selected: true),
                        _CategoryTag(label: 'Nutrition'),
                        _CategoryTag(label: 'Health'),
                        _CategoryTag(label: 'Behaviour'),
                        _CategoryTag(label: 'Grooming'),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: const AppSectionHeader(
                      eyebrow: 'EDITOR’S PICK',
                      title: 'Featured guide',
                      subtitle: 'A useful place to start this week.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: _featuredArticle(),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: const AppSectionHeader(
                      eyebrow: 'KEEP EXPLORING',
                      title: 'Care library',
                      subtitle: 'Short reads for healthier everyday habits.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: Column(
                      children: const [
                        _ArticleRow(
                          image: 'assets/images/tip_hydration.jpg',
                          title: 'Hydration basics for pets',
                          category: 'HEALTH',
                          readTime: '3 min read',
                          color: AppColors.info,
                          background: AppColors.infoContainer,
                        ),
                        SizedBox(height: AppSpacing.sm),
                        _ArticleRow(
                          image: 'assets/images/tip_exercise.jpg',
                          title: 'Daily exercise routines',
                          category: 'BEHAVIOUR',
                          readTime: '4 min read',
                          color: AppColors.secondary,
                          background: AppColors.secondaryContainer,
                        ),
                        SizedBox(height: AppSpacing.sm),
                        _ArticleRow(
                          image: 'assets/images/tip_vaccine.jpg',
                          title: 'Understanding vaccination schedules',
                          category: 'PREVENTION',
                          readTime: '6 min read',
                          color: AppColors.success,
                          background: AppColors.successContainer,
                        ),
                        SizedBox(height: AppSpacing.sm),
                        _ArticleRow(
                          image: 'assets/images/luna_cat.jpg',
                          title: 'Grooming tips for long-haired cats',
                          category: 'GROOMING',
                          readTime: '5 min read',
                          color: AppColors.accentStrong,
                          background: AppColors.accentContainer,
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

  Widget _learnHero() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.primaryStrong,
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.onPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(
                      'DAILY CARE',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.onPrimary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Small habits.\nBetter wellbeing.',
                  style: AppTypography.headlineLarge.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Practical guidance for the life you share.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.onPrimary.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            child: Image.asset(
              'assets/images/pet_care_hero.png',
              width: AppMetrics.avatarLarge * 1.3,
              height: AppMetrics.avatarLarge * 1.3,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }

  Widget _featuredArticle() {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.card),
            ),
            child: Image.asset(
              'assets/images/tip_feeding.jpg',
              width: double.infinity,
              height: 176,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CategoryTag(
                  label: 'NUTRITION',
                  selected: true,
                  compact: true,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'A thoughtful guide to feeding your pet',
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Understand portions, routines, and food choices '
                  'for different stages of your pet’s life.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      color: AppColors.iconMuted,
                      size: AppMetrics.iconSmall,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '5 min read',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    const Icon(
                      Icons.auto_stories_outlined,
                      color: AppColors.iconMuted,
                      size: AppMetrics.iconSmall,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Beginner friendly',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTag extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;

  const _CategoryTag({
    required this.label,
    this.selected = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: compact
          ? EdgeInsets.zero
          : const EdgeInsets.only(right: AppSpacing.sm),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? AppSpacing.xs : AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Center(
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: selected ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ArticleRow extends StatelessWidget {
  final String image;
  final String title;
  final String category;
  final String readTime;
  final Color color;
  final Color background;

  const _ArticleRow({
    required this.image,
    required this.title,
    required this.category,
    required this.readTime,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Image.asset(
              image,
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
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      category,
                      style: AppTypography.labelSmall.copyWith(
                        color: color,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  readTime,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.iconMuted,
          ),
        ],
      ),
    );
  }
}
