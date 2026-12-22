import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/pet.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/pet_actions.dart';
import '../widgets/pet_image.dart';
import 'main_shell.dart';
import 'slice5_screens.dart';
import '../design_system/motion.dart';

/// Typed route arguments for /pet-profile.
class PetDetailArgs {
  final Pet pet;
  final List<Pet> allPets;
  final String? heroTag;
  const PetDetailArgs({
    required this.pet,
    this.allPets = const [],
    this.heroTag,
  });
}

class PetProfileScreen extends StatefulWidget {
  final Pet pet;
  final List<Pet> allPets;
  final String? heroTag;
  final PetSaver? saver;
  final PetDeleter? deleter;
  const PetProfileScreen({
    super.key,
    required this.pet,
    this.allPets = const [],
    this.heroTag,
    this.saver,
    this.deleter,
  });
  @override
  State<PetProfileScreen> createState() => _PetProfileScreenState();
}

class _PetProfileScreenState extends State<PetProfileScreen> {
  late Pet _pet = widget.pet;
  late List<Pet> _all = widget.allPets.isEmpty ? [widget.pet] : widget.allPets;

  Future<void> _edit() async {
    final updated = await openPetForm(
      context,
      initialPet: _pet,
      saver: widget.saver,
    );
    if (updated != null && mounted) {
      setState(() {
        _pet = updated;
        _all = _all.map((p) => p.id == updated.id ? updated : p).toList();
      });
    }
  }

  Future<void> _delete() async {
    final deleted = await confirmDeletePet(
      context,
      _pet,
      deleter: widget.deleter,
    );
    if (deleted && mounted) Navigator.pop(context, true);
  }

  Future<void> _toggleFavourite() async {
    final updated = _pet.copyWith(isFavourite: !_pet.isFavourite);
    setState(() => _pet = updated);
    try {
      if (widget.saver != null) {
        await widget.saver!(updated);
      } else {
        await PetRepository.instance.setFavourite(_pet, updated.isFavourite);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _pet = _pet.copyWith(isFavourite: !updated.isFavourite));
        showSnack(context, e.toString());
      }
    }
  }

  /// No share plugin in the app: copy a plain-text summary of the real
  /// profile data to the clipboard so it can be pasted anywhere.
  Future<void> _shareSummary() async {
    final pet = _pet;
    final lines = <String>[
      '${pet.name} · ${pet.species}',
      'Breed: ${pet.breed}',
      'Age: ${pet.age} ${pet.age == 1 ? 'year' : 'years'}',
      if (pet.gender != 'Unknown') 'Gender: ${pet.gender}',
      if (pet.weightKg != null)
        'Weight: ${pet.weightKg!.toStringAsFixed(1)} kg',
      'Vaccination: ${pet.vaccinationStatus.label}',
      for (final record in pet.vaccinationRecords)
        '- ${record.name}: given ${formatDate(record.date)}, '
            'next due ${formatDate(record.nextDue)}',
      if (pet.notes.isNotEmpty) 'Notes: ${pet.notes}',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (mounted) showSnack(context, '${pet.name}\'s summary copied.');
  }

  @override
  Widget build(BuildContext context) {
    final pet = _pet;
    final status = pet.vaccinationStatus;
    final (statusBg, statusFg) = switch (status) {
      VaccinationStatus.vaccinated => (
        context.palette.successSoft,
        context.palette.success,
      ),
      VaccinationStatus.notVaccinated => (
        context.palette.dangerSoft,
        context.palette.danger,
      ),
      VaccinationStatus.unknown => (
        context.palette.warningSoft,
        context.palette.warning,
      ),
    };
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            color: context.palette.background,
            padding: const EdgeInsets.fromLTRB(
              AppTheme.screenPadding,
              10,
              AppTheme.screenPadding,
              10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: PressScale(
                    child: OutlinedButton.icon(
                      onPressed: _edit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text(
                        'Edit',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: PressScale(
                    child: FilledButton.icon(
                      onPressed: () => ShellNavigation.goToTab(context, 3),
                      icon: const Icon(
                        Icons.medical_services_rounded,
                        size: 19,
                      ),
                      label: const Text(
                        'Health Check',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          BottomNavBar(
            currentIndex: 1,
            onTabSelected: (i) => ShellNavigation.goToTab(context, i),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            12,
            AppTheme.screenPadding,
            // Clears the sticky action row + floating bottom nav.
            190,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  VetHero(
                    tag: widget.heroTag ?? pet.heroTag,
                    child: PetImage(
                      pet: pet,
                      width: double.infinity,
                      height: 330,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 14,
                    right: 14,
                    child: Row(
                      children: [
                        _OverlayButton(
                          tooltip: 'Back',
                          icon: Icons.arrow_back_rounded,
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const Spacer(),
                        _OverlayButton(
                          tooltip: pet.isFavourite
                              ? 'Remove from favourites'
                              : 'Add to favourites',
                          icon: pet.isFavourite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          iconColor: pet.isFavourite ? context.accent : null,
                          onPressed: _toggleFavourite,
                        ),
                        const SizedBox(width: 10),
                        _OverlayButton(
                          tooltip: 'Share pet summary',
                          icon: Icons.share_rounded,
                          onPressed: _shareSummary,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusFg,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status.label,
                            maxLines: 1,
                            style: TextStyle(
                              color: statusFg,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                pet.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.pets_rounded, size: 16, color: context.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${pet.species} · ${pet.breed}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              if (_all.length > 1) ...[
                const SizedBox(height: 22),
                Text(
                  'Switch pet',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _all.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final other = _all[i];
                      return ChoiceChip(
                        label: Text(
                          other.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: other.id == pet.id && other.name == pet.name,
                        onSelected: (_) => setState(() => _pet = other),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ScrollReveal(
                index: 1,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(icon: Icons.pets_rounded, label: pet.species),
                    _InfoChip(icon: Icons.badge_outlined, label: pet.breed),
                    _InfoChip(
                      icon: Icons.cake_outlined,
                      label:
                          '${pet.age} ${pet.age == 1 ? 'year' : 'years'} old',
                    ),
                    if (pet.weightKg != null)
                      _InfoChip(
                        icon: Icons.monitor_weight_outlined,
                        label: '${pet.weightKg!.toStringAsFixed(1)} kg',
                      ),
                    _InfoChip(icon: Icons.wc_rounded, label: pet.gender),
                    if (pet.dateOfBirth != null)
                      _InfoChip(
                        icon: Icons.calendar_month_outlined,
                        label: formatDate(pet.dateOfBirth),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.vaccines_rounded,
                            size: 15,
                            color: statusFg,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status.label,
                            maxLines: 1,
                            style: TextStyle(
                              color: statusFg,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.sectionGap),
              Text(
                'About ${pet.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 12),
              _SurfaceCard(
                child: Text(
                  pet.notes.isEmpty ? 'No notes yet.' : pet.notes,
                  style: TextStyle(
                    color: context.palette.ink,
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.sectionGap),
              Text(
                'Vaccination',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 12),
              _SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CheckRow(
                      icon: switch (status) {
                        VaccinationStatus.vaccinated =>
                          Icons.check_circle_rounded,
                        VaccinationStatus.notVaccinated => Icons.cancel_rounded,
                        VaccinationStatus.unknown => Icons.help_rounded,
                      },
                      iconColor: statusFg,
                      title: switch (status) {
                        VaccinationStatus.vaccinated => 'Vaccination recorded',
                        VaccinationStatus.notVaccinated => 'Not vaccinated',
                        VaccinationStatus.unknown =>
                          'Vaccination status unknown',
                      },
                      subtitle: switch (status) {
                        VaccinationStatus.vaccinated =>
                          'Records below are what you saved for ${pet.name}.',
                        VaccinationStatus.notVaccinated =>
                          'Talk to your veterinarian about a vaccination plan.',
                        VaccinationStatus.unknown => 'We do not have this information yet. Edit the profile to add it — unknown is shown honestly rather than assumed.',
                      },
                    ),
                    for (final record in pet.vaccinationRecords) ...[
                      Divider(height: 30, color: context.palette.border),
                      _CheckRow(
                        icon: Icons.check_circle_rounded,
                        iconColor: context.accent,
                        title: record.name,
                        subtitle: [
                          'Given ${formatDate(record.date)}',
                          'Next due ${formatDate(record.nextDue)}',
                          if (record.clinic.isNotEmpty)
                            'Clinic: ${record.clinic}',
                          if (record.notes.isNotEmpty) record.notes,
                        ].join('\n'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Care tools for ${pet.name}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => EmergencyQrScreen(initialPet: pet),
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const Text('Emergency QR'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FamilySharingScreen(initialPet: pet),
                      ),
                    ),
                    icon: const Icon(Icons.family_restroom_rounded, size: 18),
                    label: const Text('Share with family'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/medications'),
                    icon: const Icon(Icons.medication_rounded, size: 18),
                    label: const Text('Medications'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/lost-found'),
                    icon: const Icon(Icons.campaign_rounded, size: 18),
                    label: const Text('Lost & Found'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _delete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: context.palette.danger,
                  size: 19,
                ),
                label: Text(
                  'Delete pet',
                  style: TextStyle(color: context.palette.danger),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: context.palette.dangerSoft,
                    width: 1.4,
                  ),
                  backgroundColor: context.palette.dangerSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onPressed;
  const _OverlayButton({
    required this.tooltip,
    required this.icon,
    this.iconColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      pressedScale: 0.9,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          shape: BoxShape.circle,
          boxShadow: AppTheme.cardShadow,
        ),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, color: iconColor ?? context.palette.ink, size: 21),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  final Widget child;
  const _SurfaceCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ScrollReveal(
      index: 2,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          border: Border.all(color: context.palette.border),
          boxShadow: AppTheme.cardShadow,
        ),
        child: child,
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.chipFill,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: context.palette.muted),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.palette.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Checkmark list row used for vaccination status and records.
class _CheckRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  const _CheckRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 23),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: context.palette.muted,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
