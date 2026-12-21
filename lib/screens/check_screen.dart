import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../services/health_check_service.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/pet_actions.dart';
import '../widgets/pet_image.dart';

/// Real 3-step health check, composed as an editorial consultation:
/// (1) choose a real pet from portrait photo cards, (2) symptoms as
/// checkbox rows + duration pills + severity segmented control,
/// (3) burgundy guidance panel with a next-steps checklist.
/// State is preserved going back and forward.
class CheckScreen extends StatefulWidget {
  final Stream<List<Pet>>? petsStream;
  final List<Pet>? initialPets;
  const CheckScreen({super.key, this.petsStream, this.initialPets});
  @override
  State<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<CheckScreen> {
  int _step = 0;
  Pet? _pet;
  final Set<String> _symptoms = {};
  final Set<String> _redFlags = {};
  String? _duration;
  String? _severity;
  HealthCheckResult? _result;

  bool get _step2Valid =>
      (_symptoms.isNotEmpty || _redFlags.isNotEmpty) &&
      _duration != null &&
      _severity != null;

  void _next() {
    if (_step == 0 && _pet == null) return;
    if (_step == 1) {
      if (!_step2Valid) return;
      _result = HealthCheckService.evaluate(
        pet: _pet!,
        selectedSymptoms: _symptoms,
        selectedRedFlags: _redFlags,
        duration: _duration!,
        severity: _severity!,
      );
    }
    setState(() => _step = (_step + 1).clamp(0, 2));
  }

  /// Segmented step navigation: back freely, forward only through the
  /// same validation as the Continue button.
  void _selectStep(int index) {
    if (index == _step) return;
    if (index < _step) {
      setState(() => _step = index);
    } else if (index == _step + 1) {
      _next();
    }
  }

  void _restart() => setState(() {
    _step = 0;
    _symptoms.clear();
    _redFlags.clear();
    _duration = null;
    _severity = null;
    _result = null;
  });

  static const _headings = [
    'Who are we\nchecking today?',
    'What have\nyou noticed?',
    'Your guidance\nis ready.',
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          18,
          AppTheme.screenPadding,
          110,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---- Editorial consultation header: big step numeral ----
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '0${_step + 1}',
                  style: TextStyle(
                    color: context.accent,
                    fontSize: 62,
                    fontWeight: FontWeight.w800,
                    height: 0.95,
                    letterSpacing: -2,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HEALTH CHECK · CONSULTATION',
                          style: TextStyle(
                            color: context.accentDeep,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _headings[_step],
                          style: TextStyle(
                            color: context.palette.ink,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            height: 1.08,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Semantics(
                  label: 'Step ${_step + 1} of 3',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.accentSoft,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                    child: Text(
                      'Step ${_step + 1} of 3',
                      style: TextStyle(
                        color: context.accentDeep,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        Expanded(
                          child: Container(
                            height: 5,
                            decoration: BoxDecoration(
                              color: i <= _step
                                  ? context.accent
                                  : context.palette.border,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        if (i < 2) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // ---- Segmented step control (burgundy selected) ----
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                border: Border.all(color: context.palette.border),
              ),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Pet')),
                  ButtonSegment(value: 1, label: Text('Symptoms')),
                  ButtonSegment(value: 2, label: Text('Guidance')),
                ],
                selected: {_step},
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: context.palette.muted,
                  selectedBackgroundColor: context.accent,
                  selectedForegroundColor: Colors.white,
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onSelectionChanged: (selection) =>
                    _selectStep(selection.first),
              ),
            ),
            const SizedBox(height: 24),
            if (_step == 0) _stepPet(context),
            if (_step == 1) _stepSymptoms(context),
            if (_step == 2) _stepResult(context),
            const SizedBox(height: 26),
            Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 12),
                if (_step < 2)
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: _step == 0 ? 'Continue' : 'See guidance',
                      onPressed:
                          (_step == 0 && _pet == null) ||
                              (_step == 1 && !_step2Valid)
                          ? null
                          : _next,
                    ),
                  )
                else
                  Expanded(
                    flex: 2,
                    child: AppButton(label: 'Start again', onPressed: _restart),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            // ---- Disclaimer footnote with burgundy rule ----
            Container(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: context.accent, width: 3),
                ),
              ),
              child: Text(
                HealthCheckService.disclaimer,
                style: TextStyle(
                  color: context.palette.muted,
                  fontSize: 12.5,
                  height: 1.55,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- step 1
  Widget _stepPet(BuildContext context) {
    if (widget.initialPets != null) {
      return _petGrid(context, widget.initialPets!);
    }
    return StreamBuilder<List<Pet>>(
      stream: widget.petsStream ?? PetRepository.instance.watchPets(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return StateMessage(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load your pets',
            message: snapshot.error.toString(),
          );
        }
        return _petGrid(context, snapshot.data ?? const []);
      },
    );
  }

  Widget _petGrid(BuildContext context, List<Pet> pets) {
    if (pets.isEmpty) {
      return StateMessage(
        icon: Icons.pets_rounded,
        title: 'Add a pet first',
        message:
            'The health check works with your real pets. Add one to begin.',
        actionLabel: 'Add a pet',
        onAction: () => openPetForm(context),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tap a portrait to choose who this check is about.',
          style: TextStyle(color: context.palette.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 760
                ? 4
                : c.maxWidth >= 540
                ? 3
                : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: 218,
              ),
              // Extra tile: add another pet without leaving the flow.
              itemCount: pets.length + 1,
              itemBuilder: (context, i) {
                if (i == pets.length) return _addPetTile(context);
                return _petPortrait(context, pets[i]);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _petPortrait(BuildContext context, Pet pet) {
    final selected = _pet?.id == pet.id && _pet?.name == pet.name;
    return Semantics(
      button: true,
      selected: selected,
      label: pet.name,
      child: GestureDetector(
        onTap: () => setState(() => _pet = pet),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? context.accent : Colors.transparent,
              width: 3,
            ),
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PetImage(
                  pet: pet,
                  borderRadius: BorderRadius.zero,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xCC1D0E10),
                      ],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: selected
                          ? context.accent
                          : Colors.white.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      selected
                          ? Icons.check_rounded
                          : Icons.circle_outlined,
                      size: 17,
                      color: selected ? Colors.white : context.palette.muted,
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        '${pet.species} · ${pet.breed}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _addPetTile(BuildContext context) {
    return GestureDetector(
      onTap: () => openPetForm(context),
      child: Container(
        decoration: BoxDecoration(
          color: context.accentSoft,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.accent.withValues(alpha: 0.35)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Add a pet',
              style: TextStyle(
                color: context.accentDeep,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'New companion? Add their profile first.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.palette.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- step 2
  /// Full-width checkbox-style row that stays a [FilterChip] widget.
  Widget _checkChip({
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
    required Color selectedColor,
    required Color backgroundColor,
    Color? sideColor,
  }) {
    return LayoutBuilder(
      builder: (context, c) {
        return FilterChip(
          label: SizedBox(
            // Chip padding + checkbox glyph; keeps the row full width.
            width: c.maxWidth - 74,
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 22,
                  color: selected ? Colors.white : context.palette.muted,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected ? Colors.white : context.palette.ink,
                      fontSize: 14.5,
                      fontWeight: selected
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          selected: selected,
          showCheckmark: false,
          backgroundColor: backgroundColor,
          selectedColor: selectedColor,
          side: BorderSide(color: sideColor ?? context.palette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          labelPadding: EdgeInsets.zero,
          onSelected: onSelected,
        );
      },
    );
  }

  Widget _sectionTitle(String title, {int? selectedCount}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: context.palette.ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (selectedCount != null && selectedCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: context.accent,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
            child: Text(
              '$selectedCount selected',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  Widget _stepSymptoms(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tell us what ${_pet?.name ?? 'your pet'} is showing — '
          'start with anything urgent.',
          style: TextStyle(color: context.palette.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 16),
        // ---- Emergency panel ----
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.dangerSoft,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.palette.danger.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: context.palette.danger),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Emergency signs — select any that apply',
                      style: TextStyle(
                        color: context.palette.danger,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (final flag in HealthCheckService.redFlags) ...[
                _checkChip(
                  label: flag,
                  selected: _redFlags.contains(flag),
                  selectedColor: context.palette.danger,
                  backgroundColor: context.palette.surface,
                  sideColor: context.palette.danger.withValues(alpha: 0.4),
                  onSelected: (on) => setState(
                    () => on ? _redFlags.add(flag) : _redFlags.remove(flag),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 26),
        // ---- Symptoms grouped card ----
        _sectionTitle('Symptoms', selectedCount: _symptoms.length),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.palette.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < HealthCheckService.symptoms.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _checkChip(
                  label: HealthCheckService.symptoms[i],
                  selected: _symptoms.contains(
                    HealthCheckService.symptoms[i],
                  ),
                  selectedColor: context.accent,
                  backgroundColor: context.palette.chipFill,
                  sideColor: Colors.transparent,
                  onSelected: (on) => setState(
                    () => on
                        ? _symptoms.add(HealthCheckService.symptoms[i])
                        : _symptoms.remove(HealthCheckService.symptoms[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 26),
        // ---- Duration pills ----
        _sectionTitle('How long has this been going on?'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in HealthCheckService.durations)
              ChoiceChip(
                label: Text(option),
                selected: _duration == option,
                showCheckmark: false,
                backgroundColor: context.palette.chipFill,
                selectedColor: context.accent,
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                labelStyle: TextStyle(
                  color: _duration == option ? Colors.white : context.palette.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _duration = option),
              ),
          ],
        ),
        const SizedBox(height: 26),
        // ---- Severity segmented control + slider ----
        _sectionTitle('How severe does it seem?'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(color: context.palette.border),
          ),
          child: SegmentedButton<String>(
            segments: [
              for (final s in HealthCheckService.severities)
                ButtonSegment(value: s, label: Text(s)),
            ],
            selected: _severity == null ? const {} : {_severity!},
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: context.palette.muted,
              selectedBackgroundColor: context.accent,
              selectedForegroundColor: Colors.white,
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(vertical: 12),
              textStyle: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            onSelectionChanged: (selection) =>
                setState(() => _severity = selection.first),
          ),
        ),
        const SizedBox(height: 8),
        Slider(
          value: _severity == null
              ? 0
              : HealthCheckService.severities.indexOf(_severity!).toDouble(),
          min: 0,
          max: (HealthCheckService.severities.length - 1).toDouble(),
          divisions: HealthCheckService.severities.length - 1,
          label: _severity,
          onChanged: (v) => setState(
            () => _severity = HealthCheckService.severities[v.round()],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Less severe',
              style: TextStyle(color: context.palette.muted, fontSize: 12),
            ),
            Text(
              'More severe',
              style: TextStyle(color: context.palette.muted, fontSize: 12),
            ),
          ],
        ),
        if (!_step2Valid) ...[
          const SizedBox(height: 16),
          Text(
            'Select at least one symptom or emergency sign, a duration and a severity to continue.',
            style: TextStyle(color: context.palette.muted, fontSize: 13.5),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------- step 3
  Widget _stepResult(BuildContext context) {
    final result = _result;
    if (result == null || _pet == null) {
      return const StateMessage(
        icon: Icons.medical_services_rounded,
        title: 'No result yet',
        message: 'Go back and answer the questions first.',
      );
    }
    final (panel, icon) = switch (result.urgency) {
      Urgency.emergency => (context.palette.danger, Icons.emergency_rounded),
      Urgency.urgent => (context.accent, Icons.warning_amber_rounded),
      Urgency.seeVetSoon => (context.accent, Icons.schedule_rounded),
      Urgency.monitor => (context.accent, Icons.visibility_rounded),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ---- Burgundy guidance panel ----
        Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [panel, context.palette.primaryDeep],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      result.urgency.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                result.headline,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.18,
                  letterSpacing: -0.5,
                ),
              ),
              if (result.redFlagsFound.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Emergency signs reported: '
                    '${result.redFlagsFound.join(', ')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          'What to do now',
          style: TextStyle(
            color: context.palette.ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Work through these next steps in order.',
          style: TextStyle(color: context.palette.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.palette.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: [
              for (var i = 0; i < result.guidance.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            result.guidance[i],
                            style: TextStyle(
                              color: context.palette.ink,
                              fontSize: 15,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _summaryPill(
              _symptoms.isEmpty
                  ? 'No general symptoms'
                  : _symptoms.join(', '),
            ),
            if (_duration != null) _summaryPill(_duration!),
            if (_severity != null) _summaryPill('$_severity severity'),
          ],
        ),
      ],
    );
  }

  Widget _summaryPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.chipFill,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: context.palette.ink,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
