import 'dart:ui';
 
import 'package:flutter/material.dart';

import '../data/dummy_pets.dart';
import '../widgets/pet_card.dart';

class MyPetsScreen extends StatelessWidget {
  const MyPetsScreen({super.key});

  static const Color cream = Color(0xFFF7F4EF);
  static const Color darkText = Color(0xFF1A2E28);
  static const Color greyText = Color(0xFF7A8781);
  static const Color teal = Color(0xFF2BB5A8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =====================================
            // HEADER
            // =====================================

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 22, 12),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'My Pets',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: darkText,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'All your little companions in one place.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: greyText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 9),

                          // PET COUNT
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5F3EC),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${dummyPets.length} companions',
                              style: const TextStyle(
                                color: teal,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ADD PET BUTTON
                    Material(
                      color: teal,
                      elevation: 4,
                      shadowColor: teal.withValues(alpha: 0.3),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          Navigator.pushNamed(context, '/add-pet');
                        },
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 29,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // =====================================
            // PET LIST
            // =====================================

            Expanded(
              child: dummyPets.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.pets_rounded,
                            color: teal,
                            size: 48,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No pets added yet.',
                            style: TextStyle(
                              color: greyText,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        10,
                        20,
                        28,
                      ),
                      itemCount: dummyPets.length,

                      separatorBuilder: (context, index) {
                        return const SizedBox(height: 13);
                      },

                      itemBuilder: (context, index) {
                        final pet = dummyPets[index];

                        return PetCard(
                          key: ValueKey(pet.name),
                          name: pet.name,
                          breed: pet.breed,
                          age: pet.age,
                          imagePath: pet.imagePath,
                          isVaccinated: pet.isVaccinated,

                          // Stagger the entrance of each card.
                          animationDelay: Duration(
                            milliseconds: index * 85,
                          ),

                          // Keep the existing pet-profile route.
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              '/pet-profile',
                            );
                          },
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
