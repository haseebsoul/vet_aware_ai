import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class PetCareAwarenessScreen extends StatelessWidget {
  const PetCareAwarenessScreen({super.key});

  static const List<_LearningArticle> _articles = [
    _LearningArticle(
      'Hydration basics for pets',
      'Daily care',
      'Small routines that help keep water fresh and easy to reach.',
      Icons.water_drop_outlined,
      '4 min read',
    ),
    _LearningArticle(
      'A simple feeding rhythm',
      'Nutrition',
      'Build a predictable meal routine around your pet’s needs.',
      Icons.restaurant_outlined,
      '5 min read',
    ),
    _LearningArticle(
      'Movement and play',
      'Activity',
      'Notice what a healthy amount of movement looks like.',
      Icons.directions_run_rounded,
      '3 min read',
    ),
    _LearningArticle(
      'Keeping vaccines on track',
      'Preventive care',
      'Understand the role of regular vaccine conversations.',
      Icons.vaccines_outlined,
      '6 min read',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                wide ? AppSpacing.xxxl : AppSpacing.lg,
                AppSpacing.xl,
                wide ? AppSpacing.xxxl : AppSpacing.lg,
                AppSpacing.xxxl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppMetrics.contentMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldnoteHeading(
                        eyebrow: 'The reading room',
                        number: '07',
                        title: 'Learn',
                        subtitle: 'Useful notes for the everyday moments of pet care.',
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: 190, child: _topicIndex()),
                            const SizedBox(width: AppSpacing.xl),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _leadArticle(context, true),
                                  const SizedBox(height: AppSpacing.xl),
                                  _readingGrid(),
                                ],
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _topicIndex(),
                            const SizedBox(height: AppSpacing.lg),
                            _leadArticle(context, false),
                            const SizedBox(height: AppSpacing.xl),
                            _readingGrid(),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _topicIndex() {
    return FieldnotePanel(
      background: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Browse topics'),
          const SizedBox(height: AppSpacing.md),
          _topic('All topics', Icons.grid_view_rounded, true),
          _topic('Daily care', Icons.sunny_snowing, false),
          _topic('Nutrition', Icons.restaurant_outlined, false),
          _topic('Activity', Icons.directions_run_rounded, false),
          _topic('Preventive care', Icons.shield_outlined, false),
        ],
      ),
    );
  }

  Widget _topic(String label, IconData icon, bool selected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.citronWash : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? AppColors.ink : AppColors.inkSoft,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leadArticle(BuildContext context, bool wide) {
    return FieldnotePanel(
      background: AppColors.ink,
      padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
      child: wide
          ? Row(
              children: [
                Expanded(child: _leadText(context)),
                const SizedBox(width: AppSpacing.lg),
                const FieldnoteArtwork(
                  icon: Icons.water_drop_rounded,
                  label: 'Water and pet hydration illustration',
                  size: 176,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldnoteEyebrow('Featured field note'),
                const SizedBox(height: AppSpacing.md),
                const Center(
                  child: FieldnoteArtwork(
                    icon: Icons.water_drop_rounded,
                    label: 'Water and pet hydration illustration',
                    size: 164,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _leadText(context),
              ],
            ),
    );
  }

  Widget _leadText(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldnotePill(
          label: 'DAILY CARE · 4 MIN',
          background: AppColors.citron,
          foreground: AppColors.ink,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Hydration basics for pets',
          style: AppTypography.displaySmall.copyWith(
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Fresh water is a small routine with a big impact. '
          'Learn what to observe and when to refresh the bowl.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextButton.icon(
          onPressed: () {},
          icon: const Icon(
            Icons.arrow_forward_rounded,
            color: AppColors.citron,
          ),
          label: Text(
            'Read the field note',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _readingGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'More to explore',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ..._articles.skip(1).map(
              (article) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _ArticleCard(article: article),
              ),
            ),
      ],
    );
  }
}

class _LearningArticle {
  final String title;
  final String category;
  final String description;
  final IconData icon;
  final String readTime;

  const _LearningArticle(
    this.title,
    this.category,
    this.description,
    this.icon,
    this.readTime,
  );
}

class _ArticleCard extends StatelessWidget {
  final _LearningArticle article;

  const _ArticleCard({required this.article});

  @override
  Widget build(BuildContext context) {
    return FieldnotePanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(
              article.icon,
              color: AppColors.cobalt,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FieldnoteEyebrow(article.category),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  article.title,
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  article.description,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  article.readTime,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.cobaltDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}
