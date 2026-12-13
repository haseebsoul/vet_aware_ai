import 'package:flutter/material.dart';

import '../data/dummy_pets.dart';
import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/pet_card.dart';
import 'add_pet_screen.dart';

class MyPetsScreen extends StatefulWidget {
  const MyPetsScreen({super.key});

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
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
          backgroundColor: AppColors.primary,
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
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Pets',
                          style: AppTypography.displaySmall.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Every companion has a story.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            child: Text(
                              '${_pets.length} companions',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.primaryStrong,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      onTap: _openAddPet,
                      child: const SizedBox(
                        width: AppMetrics.avatarMedium,
                        height: AppMetrics.avatarMedium,
                        child: Icon(
                          Icons.add_rounded,
                          color: AppColors.onPrimary,
                          size: AppMetrics.iconLarge,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: _pets.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: AppMetrics.avatarLarge,
                              height: AppMetrics.avatarLarge,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.xl,
                                ),
                              ),
                              child: const Icon(
                                Icons.pets_rounded,
                                color: AppColors.primary,
                                size: AppMetrics.iconLarge,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'No pets added yet',
                              style: AppTypography.titleMedium.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Add your first companion to begin their care record.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.sm,
                        AppSpacing.xl,
                        AppSpacing.xxl,
                      ),
                      itemCount: _pets.length,
                      itemBuilder: (context, index) {
                        final pet = _pets[index];
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.md,
                          ),
                          child: PetCard(
                            key: ValueKey('${pet.name}-$index'),
                            name: pet.name,
                            breed: pet.breed,
                            age: pet.age,
                            imagePath: pet.imagePath,
                            isVaccinated: pet.isVaccinated,
                            animationDelay: Duration(
                              milliseconds: index * 85,
                            ),
                            onTap: () => _openPetDetails(pet),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
