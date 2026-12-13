import 'package:flutter/material.dart';

import '../data/dummy_pets.dart';
import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';
import '../widgets/pet_card.dart';
import 'add_pet_screen.dart';

class MyPetsScreen extends StatefulWidget {
  const MyPetsScreen({super.key});

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  // All screen instances observe the same in-memory app-session collection.
  late final List<Pet> _pets = petCollection;

  Future<void> _openAddPet() async {
    final newPet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (context) => const AddPetScreen(),
      ),
    );

    if (!mounted || newPet == null) return;

    setState(() {
      _pets.add(newPet);
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${newPet.name} was added to your pets.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cobaltDeep,
        ),
      );
  }

  void _openPetDetails(Pet pet) {
    Navigator.pushNamed(
      context,
      '/pet-profile',
      arguments: pet,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          final columns = wide ? 3 : 2;
          return SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                wide ? AppSpacing.xxxl : AppSpacing.lg,
                AppSpacing.xl,
                wide ? AppSpacing.xxxl : AppSpacing.lg,
                AppSpacing.xxxl,
              ),
              children: [
                _directoryHeader(context, wide),
                const SizedBox(height: AppSpacing.lg),
                _searchStrip(),
                const SizedBox(height: AppSpacing.lg),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: _petGallery(columns),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        flex: 3,
                        child: _spotlight(),
                      ),
                    ],
                  )
                else
                  _petGallery(columns),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _directoryHeader(BuildContext context, bool wide) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FieldnoteEyebrow('Companion directory', number: '05'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'My Pets',
                style: (wide
                        ? AppTypography.displayMedium
                        : AppTypography.displaySmall)
                    .copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your ${_pets.length} companions, all in one place.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FieldnotePill(
                label: '${_pets.length} companions',
                background: AppColors.citronWash,
                foreground: AppColors.ink,
                icon: Icons.pets_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Add a pet',
          child: Material(
            color: AppColors.cobalt,
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.md),
              onTap: _openAddPet,
              child: const SizedBox(
                width: AppMetrics.touchTargetMinimum,
                height: AppMetrics.touchTargetMinimum,
                child: Icon(Icons.add_rounded, color: AppColors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _searchStrip() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            readOnly: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Find a companion',
            ),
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
            Icons.tune_rounded,
            color: AppColors.inkSoft,
          ),
        ),
      ],
    );
  }

  Widget _petGallery(int columns) {
    if (_pets.isEmpty) {
      return FieldnotePanel(
        child: Column(
          children: [
            const FieldnoteArtwork(
              icon: Icons.pets_rounded,
              label: 'Empty pet directory illustration',
              size: 132,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No pets added yet.',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pets.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        mainAxisExtent: 292,
      ),
      itemBuilder: (context, index) {
        final pet = _pets[index];
        return PetCard(
          key: ValueKey('${pet.name}-$index'),
          name: pet.name,
          breed: pet.breed,
          age: pet.age,
          imagePath: pet.imagePath,
          isVaccinated: pet.isVaccinated,
          animationDelay: Duration.zero,
          onTap: () => _openPetDetails(pet),
        );
      },
    );
  }

  Widget _spotlight() {
    if (_pets.isEmpty) return const SizedBox.shrink();
    final pet = _pets.first;
    return FieldnotePanel(
      background: AppColors.surfaceSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Companion spotlight'),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: PetIllustration(
              imagePath: pet.imagePath,
              label: pet.name,
              size: 156,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            pet.name,
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.ink,
            ),
          ),
          Text(
            pet.breed,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FieldnotePill(
            label: pet.isVaccinated ? 'Vaccination recorded' : 'Review needed',
            background: pet.isVaccinated
                ? AppColors.successWash
                : AppColors.warningWash,
            foreground: pet.isVaccinated
                ? AppColors.success
                : AppColors.warning,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Choose any companion card to open its full pet record.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
