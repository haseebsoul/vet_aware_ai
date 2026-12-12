import 'package:flutter/material.dart';

import '../data/dummy_pets.dart';
import '../models/pet.dart';
import '../widgets/pet_card.dart';
import 'add_pet_screen.dart';

class MyPetsScreen extends StatefulWidget {
  final PetImageBytesPicker? pickImageBytes;

  const MyPetsScreen({
    super.key,
    this.pickImageBytes,
  });

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  static const Color cream = Color(0xFFF6F3EA);
  static const Color darkText = Color(0xFF183B2D);
  static const Color greyText = Color(0xFF748078);
  static const Color teal = Color(0xFF216B4C);

  // All MyPetsScreen instances use the same app-session List.
  // This keeps newly added pets available if navigation creates another shell.
  late final List<Pet> _pets = petCollection;

  // Use a typed MaterialPageRoute because AddPetScreen returns a Pet object.
  // The generic result type is important: a named route from MaterialApp's
  // routes map is created as Route<dynamic> and cannot safely be cast to
  // Route<Pet?> by Navigator.pushNamed<Pet>.
  Future<void> _openAddPet() async {
    final newPet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (context) => AddPetScreen(pickImageBytes: widget.pickImageBytes),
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
          backgroundColor: teal,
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
      backgroundColor: cream,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7F0E8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_pets.length} companions',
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
                    Material(
                      color: teal,
                      elevation: 4,
                      shadowColor: teal.withValues(alpha: 0.3),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _openAddPet,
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
            Expanded(
              child: _pets.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.pets_rounded, color: teal, size: 48),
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
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                      itemCount: _pets.length,
                      itemBuilder: (context, index) {
                        final pet = _pets[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 13),
                          child: PetCard(
                            key: ValueKey('${pet.name}-$index'),
                            name: pet.name,
                            breed: pet.breed,
                            age: pet.age,
                            imagePath: pet.imagePath,
                            imageBytes: pet.imageBytes,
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
