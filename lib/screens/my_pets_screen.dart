import 'package:material_ui/material_ui.dart';

import '../design_system/design_system.dart';
import '../models/pet.dart';
import '../services/app_preferences.dart';
import '../services/firebase_auth_service.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_actions.dart';
import '../widgets/pet_card.dart';
import '../widgets/pet_image.dart';

/// Discovery listing: oversized heading with a live count, a search pill,
/// functional species filter pills and a two-column grid of portrait
/// pet cards.
class MyPetsScreen extends StatefulWidget {
  final Stream<List<Pet>>? petsStream;
  final PetSaver? saver;
  final PetDeleter? deleter;
  final Future<void> Function(Pet pet, bool value)? onToggleFavourite;
  const MyPetsScreen({
    super.key,
    this.petsStream,
    this.saver,
    this.deleter,
    this.onToggleFavourite,
  });
  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  final _search = TextEditingController(text: AppPreferences.lastSearchQuery);
  String _query = AppPreferences.lastSearchQuery;

  /// Selected species filter; null means "All pets".
  String? _species;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    final uid = FirebaseAuthService.uid;
    if (uid != null) AppPreferences.saveLastPetSearch(uid, value);
  }

  void _clearSearch() {
    _search.clear();
    _onQueryChanged('');
  }

  void _clearFilters() {
    setState(() => _species = null);
    _clearSearch();
  }

  Future<void> _toggleFavourite(Pet pet) async {
    try {
      if (widget.onToggleFavourite != null) {
        await widget.onToggleFavourite!(pet, !pet.isFavourite);
      } else {
        await PetRepository.instance.setFavourite(pet, !pet.isFavourite);
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Pet>>(
        stream: widget.petsStream ?? PetRepository.instance.watchPets(),
        builder: (context, snapshot) {
          final all = snapshot.data ?? const <Pet>[];
          final searched = PetRepository.filterAndSort(all, _query);
          // Species present in the data, in the canonical option order
          // (unknown/custom species appended alphabetically).
          final present = all.map((p) => p.species).toSet();
          final speciesOptions = [
            for (final s in Pet.speciesOptions)
              if (present.contains(s)) s,
            ...(present.difference(Pet.speciesOptions.toSet()).toList()
              ..sort()),
          ];
          // A filter whose species no longer exists falls back to All.
          final activeSpecies = speciesOptions.contains(_species)
              ? _species
              : null;
          final pets = activeSpecies == null
              ? searched
              : searched.where((p) => p.species == activeSpecies).toList();
          final filtering = _query.isNotEmpty || activeSpecies != null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedReveal(
                child: _Header(
                  countLabel: !snapshot.hasData
                      ? 'Your companions, all in one place.'
                      : filtering
                      ? '${pets.length} of ${all.length} '
                            '${all.length == 1 ? 'pet' : 'pets'} shown'
                      : '${all.length} ${all.length == 1 ? 'companion' : 'companions'} '
                            'in your care',
                  onAdd: () => openPetForm(context, saver: widget.saver),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding,
                  22,
                  AppTheme.screenPadding,
                  0,
                ),
                child: _SearchPill(
                  controller: _search,
                  query: _query,
                  onChanged: _onQueryChanged,
                  onClear: _clearSearch,
                ),
              ),
              if (speciesOptions.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SpeciesFilterRow(
                  options: speciesOptions,
                  counts: {
                    for (final s in speciesOptions)
                      s: all.where((p) => p.species == s).length,
                  },
                  total: all.length,
                  selected: activeSpecies,
                  onSelected: (s) => setState(() => _species = s),
                ),
              ],
              const SizedBox(height: 20),
              Expanded(
                child: AnimatedReveal(
                  index: 2,
                  child: _body(context, snapshot, all, pets, filtering),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _body(
    BuildContext context,
    AsyncSnapshot<List<Pet>> snapshot,
    List<Pet> all,
    List<Pet> pets,
    bool filtering,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const SkeletonList(count: 3);
    }
    if (snapshot.hasError) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          0,
          AppTheme.screenPadding,
          120,
        ),
        child: StateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load your pets',
          message: snapshot.error.toString(),
          actionLabel: 'Clear search',
          onAction: _clearSearch,
        ),
      );
    }
    if (all.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          0,
          AppTheme.screenPadding,
          120,
        ),
        child: StateMessage(
          icon: Icons.pets_rounded,
          title: 'No pets yet',
          message: 'Add your first pet to start their care profile.',
          actionLabel: 'Add a pet',
          onAction: () => openPetForm(context, saver: widget.saver),
        ),
      );
    }
    if (pets.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          0,
          AppTheme.screenPadding,
          120,
        ),
        child: StateMessage(
          icon: Icons.search_off_rounded,
          title: 'No matches',
          message: _query.isNotEmpty
              ? 'No pets match “$_query”.'
              : 'No pets match this filter.',
          actionLabel: 'Clear filters',
          onAction: _clearFilters,
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.screenPadding,
        2,
        AppTheme.screenPadding,
        // Clears the floating bottom nav.
        120,
      ),
      child: PetGrid(
        pets: pets,
        itemBuilder: (context, pet, i) {
          return PetCard(
            pet: pet,
            // Index-qualified tag: duplicate names/ids in a
            // list can never collide.
            heroTag: '${pet.heroTag}-$i',
            onTap: () => openPetDetail(
              context,
              pet,
              allPets: all,
              heroTag: '${pet.heroTag}-$i',
            ),
            onToggleFavourite: () => _toggleFavourite(pet),
            onEdit: () =>
                openPetForm(context, initialPet: pet, saver: widget.saver),
            onDelete: () =>
                confirmDeletePet(context, pet, deleter: widget.deleter),
          );
        },
      ),
    );
  }
}

/// Eyebrow, oversized title with the live count under it, burgundy
/// Add Pet pill.
class _Header extends StatelessWidget {
  final String countLabel;
  final VoidCallback onAdd;
  const _Header({required this.countLabel, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.screenPadding,
        16,
        AppTheme.screenPadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR COMPANIONS',
                      style: TextStyle(
                        color: context.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'My Pets',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        height: 1.02,
                        letterSpacing: -1,
                        color: context.palette.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Padding(
                padding: EdgeInsets.only(top: 26),
                child: ProfileAvatarButton(),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(top: 26),
                child: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('Add Pet'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Full-width row: beside the avatar/Add Pet actions this label
          // was squeezed to "3 companions in your c…" at 390px.
          Text(
            countLabel,
            style: TextStyle(
              color: context.palette.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  const _SearchPill({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      borderSide: BorderSide(color: context.palette.border),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search by name, breed or species',
        filled: true,
        fillColor: context.palette.surface,
        prefixIcon: Icon(Icons.search_rounded, color: context.palette.muted),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.clear_rounded),
                onPressed: onClear,
              ),
        border: pillBorder,
        enabledBorder: pillBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          borderSide: BorderSide(color: context.accent, width: 1.6),
        ),
      ),
    );
  }
}

/// Horizontally scrolling species pills with live counts; the selected
/// pill is burgundy. Filtering is applied on top of the search query.
class _SpeciesFilterRow extends StatelessWidget {
  final List<String> options;
  final Map<String, int> counts;
  final int total;
  final String? selected;
  final ValueChanged<String?> onSelected;
  const _SpeciesFilterRow({
    required this.options,
    required this.counts,
    required this.total,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
      child: Row(
        children: [
          _FilterPill(
            label: 'All pets',
            count: total,
            selected: selected == null,
            onTap: () => onSelected(null),
          ),
          for (final species in options) ...[
            const SizedBox(width: 9),
            _FilterPill(
              label: species,
              count: counts[species] ?? 0,
              selected: selected == species,
              onTap: () => onSelected(species),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? context.accent : context.palette.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(
              color: selected ? context.accent : context.palette.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : context.palette.ink,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.24)
                      : context.palette.chipFill,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                ),
                child: Text(
                  '$count',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : context.palette.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
