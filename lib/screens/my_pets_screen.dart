import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';

import '../models/pet.dart';
import '../services/app_preferences.dart';
import '../services/firebase_auth_service.dart';
import '../services/pet_repository.dart';
import '../widgets/pet_card.dart';
import 'add_pet_screen.dart';

class MyPetsScreen extends StatefulWidget {
  final PetImageBytesPicker? pickImageBytes;

  const MyPetsScreen({super.key, this.pickImageBytes});

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  static const Color cream = Color(0xFFF7FAFC);
  static const Color darkText = Color(0xFF243447);
  static const Color greyText = Color(0xFF65758B);
  static const Color teal = Color(0xFF16B8A6);

  final TextEditingController _searchController = TextEditingController();
  late Stream<List<Pet>> _petsStream;

  @override
  void initState() {
    super.initState();
    _petsStream = PetRepository.instance.watchPets();
    _restoreSearchPreference();
  }

  Future<void> _restoreSearchPreference() async {
    final userId = FirebaseAuthService.currentUser?.uid;
    if (userId == null) return;
    try {
      final savedQuery = await AppPreferences.loadLastPetSearch(userId);
      if (!mounted) return;
      _searchController.text = savedQuery;
      setState(() {
        _petsStream = PetRepository.instance.watchPets(searchQuery: savedQuery);
      });
    } catch (_) {
      // A preference failure should not block access to saved pet records.
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _petsStream = PetRepository.instance.watchPets(searchQuery: value);
    });
    final userId = FirebaseAuthService.currentUser?.uid;
    if (userId != null) AppPreferences.saveLastPetSearch(userId, value);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddPet() async {
    final newPet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (context) => AddPetScreen(
          pickImageBytes: widget.pickImageBytes,
        ),
      ),
    );
    if (!mounted || newPet == null) return;
    try {
      await PetRepository.instance.addPet(newPet);
      if (!mounted) return;
      _showMessage('${newPet.name} was saved to your account.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not save this pet. Please try again. ($error)');
    }
  }

  void _openPetDetails(Pet pet) {
    Navigator.pushNamed(context, '/pet-profile', arguments: pet);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: teal,
        ),
      );
  }

  Widget _emptyState({
    required String title,
    required String subtitle,
    IconData icon = Icons.pets_rounded,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: teal, size: 48),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: darkText,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: greyText,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return VetAwareUiScope(child: Scaffold(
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
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Pets',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: darkText,
                              letterSpacing: -0.7,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Your saved companions, synced to your account.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: greyText,
                              fontWeight: FontWeight.w500,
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
                          child: Icon(Icons.add_rounded, color: Colors.white, size: 29),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by pet name, breed or notes',
                  prefixIcon: const Icon(Icons.search_rounded, color: teal),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFD9E1E8)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: teal, width: 1.4),
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Pet>>(
                stream: _petsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: teal),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.cloud_off_rounded, color: teal, size: 42),
                            const SizedBox(height: 12),
                            const Text(
                              'We could not load your pets.',
                              style: TextStyle(color: darkText, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Check your connection and Firebase access, then try again.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: greyText, fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _petsStream = PetRepository.instance.watchPets(
                                    searchQuery: _searchController.text,
                                  );
                                });
                              },
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final pets = snapshot.data ?? const <Pet>[];
                  if (pets.isEmpty) {
                    if (_searchController.text.trim().isNotEmpty) {
                      return _emptyState(
                        title: 'No matching pets',
                        subtitle: 'Try another name, breed or note, or clear your search.',
                        icon: Icons.search_off_rounded,
                      );
                    }
                    return _emptyState(
                      title: 'No pets saved yet',
                      subtitle: 'Tap the plus button to add your first pet. Your records will stay here after you restart the app.',
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                        child: Text(
                          '${pets.length} ${pets.length == 1 ? 'companion' : 'companions'}',
                          style: const TextStyle(
                            color: teal,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                          itemCount: pets.length,
                          itemBuilder: (context, index) {
                            final pet = pets[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 13),
                              child: PetCard(
                                key: ValueKey(pet.id ?? pet.name),
                                name: pet.name,
                                breed: pet.breed,
                                age: pet.age,
                                imagePath: pet.imagePath,
                                imageBytes: pet.imageBytes,
                                isVaccinated: pet.isVaccinated,
                                petId: pet.id,
                                isFavorite: pet.isFavorite,
                                animationDelay: Duration(milliseconds: index * 85),
                                onTap: () => _openPetDetails(pet),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ));
  }
}
