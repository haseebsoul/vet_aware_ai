import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class CheckScreen extends StatelessWidget {
  const CheckScreen({super.key});

  static const List<_Symptom> _symptoms = [
    _Symptom(Icons.restaurant_rounded, 'Stomach upset', 'Appetite, vomiting or digestion'),
    _Symptom(Icons.bolt_outlined, 'Low energy', 'Less play or unusual tiredness'),
    _Symptom(Icons.water_drop_outlined, 'Drinking changes', 'More or less water than usual'),
    _Symptom(Icons.directions_walk_rounded, 'Movement changes', 'Limping, stiffness or discomfort'),
    _Symptom(Icons.mood_bad_outlined, 'Behaviour changes', 'Hiding, restlessness or irritation'),
    _Symptom(Icons.visibility_outlined, 'Eyes or skin', 'Redness, discharge or irritation'),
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
                        eyebrow: 'Wellbeing check-in',
                        number: '06',
                        title: 'Health Check',
                        subtitle: 'A guided way to organize what you have noticed.',
                      ),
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
                                  _petPicker(),
                                  const SizedBox(height: AppSpacing.lg),
                                  _symptomMatrix(),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  _durationPanel(),
                                  const SizedBox(height: AppSpacing.lg),
                                  _uploadPanel(),
                                  const SizedBox(height: AppSpacing.lg),
                                  _continuePanel(),
                                ],
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _petPicker(),
                            const SizedBox(height: AppSpacing.lg),
                            _symptomMatrix(),
                            const SizedBox(height: AppSpacing.lg),
                            _durationPanel(),
                            const SizedBox(height: AppSpacing.lg),
                            _uploadPanel(),
                            const SizedBox(height: AppSpacing.lg),
                            _continuePanel(),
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

  Widget _petPicker() {
    return FieldnotePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('01 · Patient'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Who needs a check-in?',
            style: AppTypography.titleLarge.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: const [
              _PetChoice(name: 'Luna', icon: Icons.pets_rounded, selected: true),
              _PetChoice(name: 'Bella', icon: Icons.pets_rounded),
              _PetChoice(name: 'Max', icon: Icons.pets_rounded),
              _PetChoice(name: 'Coco', icon: Icons.flutter_dash),
            ],
          ),
        ],
      ),
    );
  }

  Widget _symptomMatrix() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldnoteEyebrow('02 · Observations'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'What have you noticed?',
          style: AppTypography.titleLarge.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth >= 560 ? 2 : 1;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _symptoms.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: count,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                mainAxisExtent: 120,
              ),
              itemBuilder: (context, index) => _SymptomCard(
                symptom: _symptoms[index],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _durationPanel() {
    return FieldnotePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('03 · Timeline'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'How long has it been?',
            style: AppTypography.titleLarge.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.md),
          const Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _DurationChoice('Today', selected: false),
              _DurationChoice('1–3 days', selected: true),
              _DurationChoice('1 week', selected: false),
              _DurationChoice('2+ weeks', selected: false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _uploadPanel() {
    return FieldnotePanel(
      background: AppColors.surfaceSoft,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: const Icon(
              Icons.add_a_photo_outlined,
              color: AppColors.cobalt,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add a photo',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  'Optional visual notes for your vet.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
  }

  Widget _continuePanel() {
    return FieldnoteAction(
      label: 'Continue check-in',
      icon: Icons.arrow_forward_rounded,
      onPressed: () {},
    );
  }
}

class _Symptom {
  final IconData icon;
  final String title;
  final String description;

  const _Symptom(this.icon, this.title, this.description);
}

class _SymptomCard extends StatelessWidget {
  final _Symptom symptom;

  const _SymptomCard({required this.symptom});

  @override
  Widget build(BuildContext context) {
    return FieldnotePanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.cobaltWash,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(symptom.icon, color: AppColors.cobaltDeep),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  symptom.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  symptom.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(
            Icons.add_circle_outline_rounded,
            color: AppColors.inkSoft,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _PetChoice extends StatelessWidget {
  final String name;
  final IconData icon;
  final bool selected;

  const _PetChoice({
    required this.name,
    required this.icon,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return FieldnotePill(
      label: name,
      background: selected ? AppColors.citronWash : AppColors.surfaceSoft,
      foreground: AppColors.ink,
      icon: icon,
    );
  }
}

class _DurationChoice extends StatelessWidget {
  final String label;
  final bool selected;

  const _DurationChoice(this.label, {required this.selected});

  @override
  Widget build(BuildContext context) {
    return FieldnotePill(
      label: label,
      background: selected ? AppColors.cobalt : AppColors.surfaceSoft,
      foreground: selected ? AppColors.white : AppColors.ink,
    );
  }
}
