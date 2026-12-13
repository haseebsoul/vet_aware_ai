import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/fieldnote_widgets.dart';

class PetProfileScreen extends StatelessWidget {
  final Pet pet;

  const PetProfileScreen({super.key, required this.pet});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          final record = _record(context, wide);
          if (!wide) return record;
          return Row(
            children: [
              TrailDock(
                currentIndex: 1,
                onTabSelected: (index) => _goToSection(context, index),
              ),
              Expanded(child: record),
            ],
          );
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          return constraints.maxWidth >= AppMetrics.wideBreakpoint
              ? const SizedBox.shrink()
              : const BottomNavBar(activeIndex: 1);
        },
      ),
    );
  }

  Widget _record(BuildContext context, bool wide) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          wide ? AppSpacing.xxxl : AppSpacing.lg,
          AppSpacing.lg,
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
                _profileHeader(context, wide),
                const SizedBox(height: AppSpacing.lg),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: _identityPanel()),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            _medicalPanel(),
                            const SizedBox(height: AppSpacing.lg),
                            _supportPanels(),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _identityPanel(),
                      const SizedBox(height: AppSpacing.lg),
                      _medicalPanel(),
                      const SizedBox(height: AppSpacing.lg),
                      _supportPanels(),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileHeader(BuildContext context, bool wide) {
    final backButton = IconButton(
      onPressed: () => Navigator.pop(context),
      constraints: const BoxConstraints(
        minWidth: AppMetrics.touchTargetMinimum,
        minHeight: AppMetrics.touchTargetMinimum,
      ),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.border),
      ),
      icon: const Icon(Icons.arrow_back_rounded),
    );

    final heading = Text(
      'Pet Profile',
      style: AppTypography.titleLarge.copyWith(
        color: AppColors.ink,
      ),
    );

    const tag = FieldnotePill(
      label: 'PET RECORD',
      background: AppColors.citronWash,
      foreground: AppColors.ink,
    );

    if (wide) {
      return Row(
        children: [
          backButton,
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: heading),
          tag,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            backButton,
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: heading),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        const Align(
          alignment: Alignment.centerRight,
          child: tag,
        ),
      ],
    );
  }

  Widget _identityPanel() {
    return FieldnotePanel(
      background: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Companion identity'),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Hero(
              tag: 'pet-${pet.name}',
              child: PetIllustration(
                imagePath: pet.imagePath,
                label: pet.name,
                size: 150,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            pet.name,
            style: AppTypography.displaySmall.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            pet.breed,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              FieldnotePill(
                label: pet.age == 1 ? '1 year old' : '${pet.age} years old',
              ),
              FieldnotePill(
                label: pet.isVaccinated ? 'Vaccinated' : 'Review needed',
                background: pet.isVaccinated
                    ? AppColors.successWash
                    : AppColors.warningWash,
                foreground: pet.isVaccinated
                    ? AppColors.success
                    : AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _medicalPanel() {
    return FieldnotePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Health record'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Medical History',
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Health updates at a glance',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final completed = Text(
                '2 of 3 vaccines completed',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.ink,
                ),
              );
              final percentage = Text(
                '67%',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.cobaltDeep,
                ),
              );
              if (constraints.maxWidth < 300) {
                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: AppSpacing.xxs,
                  children: [completed, percentage],
                );
              }
              return Row(
                children: [
                  Expanded(child: completed),
                  percentage,
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: const LinearProgressIndicator(
              value: 0.67,
              minHeight: 8,
              backgroundColor: AppColors.surfaceSoft,
              valueColor: AlwaysStoppedAnimation(AppColors.cobalt),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Completed',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _vaccineRow(
            name: 'Rabies Vaccine',
            date: '23 Jun 2023',
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
          ),
          const SizedBox(height: AppSpacing.sm),
          _vaccineRow(
            name: 'FVRCP Vaccine',
            date: '12 Jun 2023',
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Upcoming',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _vaccineRow(
            name: 'Booster Vaccine',
            date: '24 Aug 2026',
            icon: Icons.schedule_rounded,
            color: AppColors.warning,
          ),
        ],
      ),
    );
  }

  Widget _supportPanels() {
    return Column(
      children: [
        FieldnotePanel(
          background: AppColors.surfaceSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldnoteEyebrow('Personality notes'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Pet Lifestyle',
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  FieldnotePill(label: 'Nocturnal'),
                  FieldnotePill(label: 'Playful'),
                  FieldnotePill(label: 'Calm'),
                  FieldnotePill(label: 'Quiet'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FieldnotePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xxs,
                children: [
                  const Icon(
                    Icons.sticky_note_2_outlined,
                    color: AppColors.cobalt,
                  ),
                  Expanded(
                    child: Text(
                      'Owner Notes',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                pet.notes.trim().isNotEmpty
                    ? pet.notes
                    : '${pet.name} is a ${pet.breed.toLowerCase()} and is part of your family.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _vaccineRow({
    required String name,
    required String date,
    required IconData icon,
    required Color color,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final vaccineIcon = Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.vaccines_rounded,
            color: AppColors.cobalt,
          ),
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              softWrap: true,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.ink,
              ),
            ),
            Text(
              date,
              softWrap: true,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.inkSoft,
              ),
            ),
          ],
        );
        final status = Icon(icon, color: color, size: 19);

        if (constraints.maxWidth < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  vaccineIcon,
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: details),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: status,
              ),
            ],
          );
        }

        return Row(
          children: [
            vaccineIcon,
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: details),
            status,
          ],
        );
      },
    );
  }

  void _goToSection(BuildContext context, int index) {
    const routes = ['/home', '/pets', '/check', '/learn', '/profile'];
    Navigator.pushReplacementNamed(context, routes[index]);
  }
}
