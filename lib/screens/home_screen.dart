import 'package:flutter/material.dart';

import '../data/dummy_pets.dart';
import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onViewAllPets;

  const HomeScreen({super.key, this.onViewAllPets});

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
                      _welcomeHeader(context, wide),
                      const SizedBox(height: AppSpacing.xl),
                      _statRow(),
                      const SizedBox(height: AppSpacing.xl),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _careFocus(context, wide),
                                  const SizedBox(height: AppSpacing.xl),
                                  _petDirectory(context, wide),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  _nextVisit(),
                                  const SizedBox(height: AppSpacing.lg),
                                  _fieldnoteTip(),
                                ],
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _careFocus(context, wide),
                            const SizedBox(height: AppSpacing.xl),
                            _nextVisit(),
                            const SizedBox(height: AppSpacing.xl),
                            _petDirectory(context, wide),
                            const SizedBox(height: AppSpacing.xl),
                            _fieldnoteTip(),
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

  Widget _welcomeHeader(BuildContext context, bool wide) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldnoteEyebrow('Your care overview', number: '04'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Morning, Haseeb 👋',
                style: (wide
                        ? AppTypography.displayMedium
                        : AppTypography.displaySmall)
                    .copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                "Here's what matters for your companions today.",
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          width: AppMetrics.touchTargetMinimum,
          height: AppMetrics.touchTargetMinimum,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }

  Widget _statRow() {
    final count = petCollection.length.toString();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppSpacing.sm * 2) / 3;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _statCard(width, count, 'Companions', Icons.pets_rounded),
            _statCard(width, '04', 'Care notes', Icons.fact_check_outlined),
            _statCard(width, '02', 'Upcoming', Icons.calendar_month_outlined),
          ],
        );
      },
    );
  }

  Widget _statCard(double width, String value, String label, IconData icon) {
    return SizedBox(
      width: width,
      child: FieldnotePanel(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.cobalt, size: 20),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              style: AppTypography.headlineMedium.copyWith(
                color: AppColors.ink,
              ),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _careFocus(BuildContext context, bool wide) {
    return FieldnotePanel(
      background: AppColors.ink,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: wide
          ? Row(
              children: [
                Expanded(child: _careFocusText()),
                const SizedBox(width: AppSpacing.md),
                const FieldnoteArtwork(
                  icon: Icons.health_and_safety_rounded,
                  label: 'Daily pet wellbeing illustration',
                  size: 132,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _careFocusText(),
                const SizedBox(height: AppSpacing.md),
                const Center(
                  child: FieldnoteArtwork(
                    icon: Icons.health_and_safety_rounded,
                    label: 'Daily pet wellbeing illustration',
                    size: 142,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _careFocusText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldnotePill(
          label: 'TODAY’S FOCUS',
          background: AppColors.citron,
          foreground: AppColors.ink,
          icon: Icons.bolt_rounded,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Keep routines\nin view.',
          style: AppTypography.displaySmall.copyWith(
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'A quick check-in today helps you stay ahead of small changes.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.white,
          ),
        ),
      ],
    );
  }

  Widget _nextVisit() {
    return FieldnotePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('On the calendar'),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                constraints: const BoxConstraints(minHeight: 60),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.citronWash,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '24',
                      style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'AUG',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booster vaccine',
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Luna · Follow-up reminder',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _petDirectory(BuildContext context, bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldnoteSectionTitle(
          title: 'Your companions',
          action: 'View all',
          onAction: onViewAllPets,
        ),
        const SizedBox(height: AppSpacing.sm),
        ...petCollection.take(4).map((pet) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _petPreview(context, pet),
            )),
      ],
    );
  }

  Widget _petPreview(BuildContext context, Pet pet) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        onTap: () => Navigator.pushNamed(
          context,
          '/pet-profile',
          arguments: pet,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              PetIllustration(
                imagePath: pet.imagePath,
                label: pet.name,
                size: 58,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      pet.breed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                pet.isVaccinated
                    ? Icons.verified_outlined
                    : Icons.schedule_rounded,
                color: pet.isVaccinated
                    ? AppColors.success
                    : AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldnoteTip() {
    return FieldnotePanel(
      background: AppColors.citronWash,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.citron,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Field note',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Keep water bowls clean and easy to reach throughout the day.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.ink,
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
