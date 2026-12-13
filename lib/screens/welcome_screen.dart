import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          final intro = _intro(context, wide);
          final artwork = _artwork(context, wide);
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 36 : AppSpacing.lg,
                vertical: wide ? 28 : AppSpacing.xl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppMetrics.contentMaxWidth,
                  ),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 6, child: intro),
                            const SizedBox(width: AppSpacing.xxxl),
                            Expanded(flex: 5, child: artwork),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _brand(),
                            const SizedBox(height: AppSpacing.xxxl),
                            intro,
                            const SizedBox(height: AppSpacing.xl),
                            artwork,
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

  Widget _brand() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.pets_rounded, color: AppColors.white),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          'VETAWARE',
          style: AppTypography.labelLarge.copyWith(
            color: AppColors.ink,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _intro(BuildContext context, bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wide) _brand(),
        if (wide) const SizedBox(height: AppSpacing.section),
        const FieldnoteEyebrow('A clearer way to care', number: '01'),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Care that keeps\nup with them.',
          style: (wide
                  ? AppTypography.displayLarge
                  : AppTypography.displayMedium)
              .copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'One calm place to follow your pet’s wellbeing, '
          'keep everyday care in view, and feel prepared for the next vet visit.',
          style: AppTypography.bodyLarge.copyWith(
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FieldnoteAction(
          label: 'Get started',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => Navigator.pushNamed(context, '/login'),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: const [
            FieldnotePill(label: 'Pet records'),
            FieldnotePill(label: 'Care reminders'),
            FieldnotePill(label: 'Daily learning'),
          ],
        ),
      ],
    );
  }

  Widget _artwork(BuildContext context, bool wide) {
    return FieldnotePanel(
      background: AppColors.surface,
      padding: EdgeInsets.all(wide ? AppSpacing.xxxl : AppSpacing.xl),
      child: Column(
        children: [
          const FieldnoteEyebrow('Your pet-care field guide'),
          const SizedBox(height: AppSpacing.md),
          FieldnoteArtwork(
            icon: Icons.pets_rounded,
            label: 'Geometric pet illustration',
            size: wide ? 290 : 208,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Small details. Better days.',
            textAlign: TextAlign.center,
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'A thoughtful home for the moments that matter.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
