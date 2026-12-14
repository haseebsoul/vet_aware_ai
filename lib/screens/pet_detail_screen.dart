import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../widgets/bottom_nav_bar.dart';
import '../models/pet.dart';
import '../services/pet_repository.dart';
import '../models/care_reminder.dart';
import '../services/reminder_repository.dart';
import 'add_pet_screen.dart';

// =====================================================
// PET PROFILE SCREEN — polished, no bugs.
// =====================================================
class PetProfileScreen extends StatelessWidget {
  final Pet pet;

  const PetProfileScreen({super.key, required this.pet});

  // Palette.
  static const Color cream = Color(0xFFF7FAFC);
  static const Color darkText = Color(0xFF243447);
  static const Color greyText = Color(0xFF65758B);
  static const Color mintDeep = Color(0xFF16B8A6);
  static const Color mintLight = Color(0xFFE4F6F3);
  static const Color amber = Color(0xFF16B8A6);
  static const Color amberLight = Color(0xFFEAF0F5);
  static const Color lavender = Color(0xFFEAF0F5);
  static const Color purpleDeep = Color(0xFF65758B);
  static const Color pink = Color(0xFFEAF0F5);
  static const Color pinkDeep = Color(0xFF65758B);
  static const Color blueLight = Color(0xFFEAF0F5);
  static const Color blueDeep = Color(0xFF65758B);

  @override
  Widget build(BuildContext context) {
    return VetAwareUiScope(child: Scaffold(
      backgroundColor: cream,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 140),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // =========================================
            // TOP BAR
            // =========================================
            Container(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.of(context).padding.top + 12,
                20,
                16,
              ),
              color: cream,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox.expand(
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: darkText,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Pet Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: darkText,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Pet actions',
                    onSelected: (action) {
                      if (action == 'edit') _editPet(context);
                      if (action == 'delete') _deletePet(context);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 19),
                            SizedBox(width: 10),
                            Text('Edit pet'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red, size: 19),
                            SizedBox(width: 10),
                            Text('Delete pet', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    icon: const Icon(Icons.more_vert_rounded, color: darkText),
                  ),
                  StreamBuilder<List<Pet>>(
                    stream: PetRepository.instance.watchPets(),
                    builder: (context, snapshot) {
                      final pets = snapshot.data ?? [pet];
                      return PopupMenuButton<Pet>(
                        tooltip: 'Switch pet',
                        onSelected: (selected) => Navigator.pushReplacementNamed(context, '/pet-profile', arguments: selected),
                        itemBuilder: (context) => [for (final item in pets) PopupMenuItem(value: item, child: Text(item.name))],
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))]),
                          child: Row(children: [
                            Container(width: 30, height: 30, decoration: BoxDecoration(shape: BoxShape.circle, image: DecorationImage(image: pet.imageBytes == null ? AssetImage(pet.imagePath) : MemoryImage(pet.imageBytes!), fit: BoxFit.cover))),
                            const SizedBox(width: 8), Text(pet.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: darkText)),
                            const SizedBox(width: 4), const Icon(Icons.keyboard_arrow_down_rounded, color: darkText, size: 18),
                          ]),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // =========================================
            // HERO PHOTO — back button overlaid on image.
            // =========================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(
                  children: [
                    // Photo.
                    SizedBox(
                      height: 260,
                      width: double.infinity,
                      child: Hero(
                        tag: 'pet-${pet.name}',
                        child: pet.imageBytes == null
                            ? Image.asset(
                                pet.imagePath,
                                fit: BoxFit.cover,
                              )
                            : Image.memory(
                                pet.imageBytes!,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),

                    // Soft dark gradient at bottom.
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 100,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.35),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Bottom info on photo.
                    Positioned(
                      left: 20,
                      bottom: 18,
                      right: 20,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pet.name,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  pet.breed,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Edit button on the photo.
                          InkWell(
                            onTap: () => _editPet(context),
                            borderRadius: BorderRadius.circular(30),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.edit_outlined,
                                color: darkText,
                                size: 17,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: mintLight)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Pet details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: darkText)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, children: [
                    _infoChip('Age', pet.age == 1 ? '1 year' : '${pet.age} years', lavender, purpleDeep),
                    _infoChip('Breed', pet.breed.isEmpty ? 'Not provided' : pet.breed, mintLight, mintDeep),
                    _infoChip('Vaccination', pet.isVaccinated ? 'Marked vaccinated' : 'Not marked', amberLight, amber),
                  ]),
                  const SizedBox(height: 14),
                  StreamBuilder<List<CareReminder>>(
                    stream: ReminderRepository.instance.watch(includeCompleted: false),
                    builder: (context, snapshot) {
                      final due = (snapshot.data ?? const <CareReminder>[]).where((r) => r.petId == pet.id).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt));
                      if (due.isEmpty) return const Text('No upcoming care reminders for this pet.');
                      return ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.notifications_active_outlined), title: Text('Next: ${due.first.title}'), subtitle: Text(due.first.dueAt.toLocal().toString()), onTap: () => Navigator.pushNamed(context, '/reminders', arguments: pet.id));
                    },
                  ),
                  const SizedBox(height: 8),
                  SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => Navigator.pushNamed(context, '/health-records', arguments: pet), icon: const Icon(Icons.medical_information_outlined), label: const Text('Health records and timeline'))),
                  SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => Navigator.pushNamed(context, '/reminders', arguments: pet.id), icon: const Icon(Icons.notifications_none), label: const Text('Care reminders'))),
                  SizedBox(width: double.infinity, child: FilledButton.tonalIcon(onPressed: () => Navigator.pushNamed(context, '/find-vet'), icon: const Icon(Icons.search), label: const Text('Find a veterinarian'))),
                ]),
              ),
            ),
            const SizedBox(height: 20),            // =========================================
            // OWNER NOTE CARD — fills the empty space.
            // =========================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.notes_rounded,
                          color: amber,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Owner Notes',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: darkText,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pet.notes.trim().isNotEmpty
                          ? pet.notes
                          : '${pet.name} is a ${pet.breed.toLowerCase()} and is part of your family.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: greyText,
                        height: 1.6,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(activeIndex: 1),
    ));
  }

  Future<void> _editPet(BuildContext context) async {
    final updatedPet = await Navigator.of(context).push<Pet>(
      MaterialPageRoute<Pet>(
        builder: (context) => AddPetScreen(initialPet: pet),
      ),
    );
    if (updatedPet == null) return;

    try {
      await PetRepository.instance.updatePet(updatedPet);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pet details updated successfully.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update this pet. Please try again. ($error)'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deletePet(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete pet?'),
        content: Text('Remove ${pet.name} and its saved record from your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      final id = pet.id;
      if (id == null || id.isEmpty) {
        throw StateError('This pet has no Firestore document ID.');
      }
      await PetRepository.instance.deletePet(id);
      if (!context.mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete this pet. Please try again. ($error)'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // =====================================================
  // HELPER: Info chip.
  // =====================================================
  Widget _infoChip(
    String label,
    String value,
    Color bgColor,
    Color textColor,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: textColor.withValues(alpha: 0.7),
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: textColor,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================

}
