import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../services/pet_repository.dart';

// =====================================================
// HOME SCREEN — refined professional design.
// =====================================================
class HomeScreen extends StatelessWidget {
  final VoidCallback? onViewAllPets;

  const HomeScreen({super.key, this.onViewAllPets});
  // Palette.
  static const Color cream = Color(0xFFF6F3EA);
  static const Color darkText = Color(0xFF183B2D);
  static const Color greyText = Color(0xFF748078);
  static const Color softGrey = Color(0xFF748078);
  static const Color mintDeep = Color(0xFF216B4C);
  static const Color mintLight = Color(0xFFE7F0E8);
  static const Color mintAccent = Color(0xFFC7D9CC);
  static const Color lavender = Color(0xFFEEF2EA);
  static const Color lavenderAccent = Color(0xFFD6E3D8);
  static const Color purpleDeep = Color(0xFF567468);
  static const Color teal = Color(0xFF216B4C);
  static const Color amber = Color(0xFFB9833D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =========================================
            // TOP NAVBAR — green gradient.
            // =========================================
            Container(
              padding: EdgeInsets.fromLTRB(
                24,
                MediaQuery.of(context).padding.top + 16,
                24,
                24,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF216B4C), Color(0xFF174F39)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Morning, Haseeb 👋',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              "How's the little pal doing today?",
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xE6FFFFFF),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.notifications_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 10,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: amber,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/user_avatar.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      StreamBuilder<List<Pet>>(
                        stream: PetRepository.instance.watchPets(),
                        builder: (context, snapshot) => _navStat(
                          (snapshot.data?.length ?? 0).toString(),
                          'Pets',
                        ),
                      ),
                      _navDivider(),
                      _navStat('4', 'Vaccines'),
                      _navDivider(),
                      _navStat('2', 'Upcoming'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            StreamBuilder<List<Pet>>(
              stream: PetRepository.instance.watchPets(),
              builder: (context, snapshot) {
                final pets = snapshot.data ?? const <Pet>[];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader(
                      'Your Pet Today',
                      'View all',
                      onActionTap: onViewAllPets,
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: CircularProgressIndicator(color: mintDeep),
                        ),
                      )
                    else if (snapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                        child: Text(
                          'Your pet summary is temporarily unavailable. Open My Pets to retry.',
                          style: TextStyle(color: greyText, fontSize: 12),
                        ),
                      )
                    else if (pets.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: mintAccent),
                          ),
                          child: const Text(
                            'Your pet records will appear here after you add your first companion.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: greyText, fontSize: 12.5),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(26),
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/pet-profile',
                            arguments: pets.first,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: mintAccent, width: 1.2),
                              boxShadow: [
                                BoxShadow(
                                  color: mintDeep.withValues(alpha: 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 68,
                                  height: 68,
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: mintAccent,
                                  ),
                                  child: ClipOval(
                                    child: pets.first.imageBytes == null
                                        ? Image.asset(
                                            pets.first.imagePath.isEmpty
                                                ? 'assets/images/pet_care_hero.png'
                                                : pets.first.imagePath,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const Icon(Icons.pets_rounded),
                                          )
                                        : Image.memory(
                                            pets.first.imageBytes!,
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pets.first.name,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: darkText,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${pets.first.breed} · ${pets.first.age} ${pets.first.age == 1 ? 'yr' : 'yrs'}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: greyText,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: pets.first.isVaccinated
                                              ? mintLight
                                              : const Color(0xFFFAF1DD),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          pets.first.isVaccinated
                                              ? 'Vaccinated'
                                              : 'Vaccination needed',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: pets.first.isVaccinated
                                                ? mintDeep
                                                : amber,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: greyText),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

                        // =========================================
            // SECTION: Recommended Vets
            // =========================================
            _sectionHeader('Recommended Vets', 'See all'),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Vets specialized for your companions',
                style: TextStyle(fontSize: 12, color: greyText),
              ),
            ),
            const SizedBox(height: 12),

            // -----------------------------------------
            // VET CARD — refined lavender.
            // Gradient + better badge + refined text.
            // -----------------------------------------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: lavenderAccent, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: purpleDeep.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Doctor row.
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: lavenderAccent,
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: Icon(
                                Icons.medical_services_rounded,
                                color: purpleDeep,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Dr. Stephanie Dollores',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: darkText,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Feline Specialist · 10+ yrs',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: greyText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Rating badge.
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFEFA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: amber.withValues(alpha: 0.2),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.star_rounded,
                                  color: amber,
                                  size: 14,
                                ),
                                SizedBox(width: 3),
                                Text(
                                  '4.9',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: darkText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Divider.
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 18),
                      color: lavenderAccent.withValues(alpha: 0.6),
                    ),

                    // Specialty chips.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 6,
                          children: [
                            _chip('Vaccines', purpleDeep, lavender),
                            _chip('Nutrition', purpleDeep, lavender),
                            _chip('Behavior', purpleDeep, lavender),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Location + time.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        children: [
                          Row(
                            children: const [
                              Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: greyText,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'VetAware Clinic · 2.3 km',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: greyText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: const [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: greyText,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Available Today · 12:00 – 20:00',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: greyText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Book button.
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: purpleDeep,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.calendar_today_rounded, size: 16),
                              SizedBox(width: 8),
                              Text(
                                'Book Appointment',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            // =========================================
            // SECTION: My Pets
            // =========================================
            _sectionHeader('My Pets', 'View all', onActionTap: onViewAllPets),
            const SizedBox(height: 12),

            StreamBuilder<List<Pet>>(
              stream: PetRepository.instance.watchPets(),
              builder: (context, snapshot) {
                final pets = snapshot.data ?? const <Pet>[];
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: mintDeep),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                    child: Text(
                      'Could not load your saved pets. Open My Pets to retry.',
                      style: TextStyle(color: greyText, fontSize: 12),
                    ),
                  );
                }
                if (pets.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                    child: Text(
                      'No pets saved yet. Add a companion to see it here.',
                      style: TextStyle(color: greyText, fontSize: 12),
                    ),
                  );
                }
                final visiblePets = pets.take(4).toList();
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      for (var index = 0; index < visiblePets.length; index++) ...[
                        if (index > 0) const SizedBox(height: 12),
                        _PetRow(
                          image: visiblePets[index].imagePath.isEmpty
                              ? 'assets/images/pet_care_hero.png'
                              : visiblePets[index].imagePath,
                          imageBytes: visiblePets[index].imageBytes,
                          name: visiblePets[index].name,
                          breed: visiblePets[index].breed,
                          age: '${visiblePets[index].age} ${visiblePets[index].age == 1 ? 'yr' : 'yrs'}',
                          health: visiblePets[index].isVaccinated
                              ? 'Vaccinated'
                              : 'Vaccination needed',
                          healthColor: visiblePets[index].isVaccinated
                              ? mintDeep
                              : amber,
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/pet-profile',
                            arguments: visiblePets[index],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Home previews now open the matching saved Firestore pet directly.

  // =====================================================
  // Section header.
  // =====================================================
  Widget _sectionHeader(
    String title,
    String action, {
    VoidCallback? onActionTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: darkText,
              letterSpacing: -0.3,
            ),
          ),
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                action,
                style: const TextStyle(
                  fontSize: 12,
                  color: teal,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Nav stat inside navbar.
  Widget _navStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xCCFFFFFF),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _navDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withValues(alpha: 0.3),
    );
  }

  // Chip for specialties.
  Widget _chip(String label, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

// =====================================================
// PET ROW — horizontal card: photo left, info right.
// Handles any image ratio via BoxFit.cover.
// =====================================================
class _PetRow extends StatelessWidget {
  final String image;
  final Uint8List? imageBytes;
  final String name;
  final String breed;
  final String age;
  final String health;
  final Color healthColor;
  final VoidCallback? onTap;

  const _PetRow({
    required this.image,
    this.imageBytes,
    required this.name,
    required this.breed,
    required this.age,
    required this.health,
    required this.healthColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            // -----------------------------------------
            // PHOTO on the LEFT — square + colored ring.
            // BoxFit.cover crops any image to a clean
            // square without distortion.
            // -----------------------------------------
            Container(
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: healthColor.withValues(alpha: 0.4),
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: imageBytes == null
                    ? Image.asset(image, fit: BoxFit.cover)
                    : Image.memory(imageBytes!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 14),

            // -----------------------------------------
            // INFO in the MIDDLE.
            // -----------------------------------------
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Name + health dot next to it.
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF183B2D),
                            letterSpacing: -0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: healthColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Breed · Age.
                  Text(
                    '$breed · $age',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF748078),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // Health status text (small, colored).
                  Text(
                    health,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: healthColor,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),

            // -----------------------------------------
            // CHEVRON on the RIGHT (tap indicator).
            // -----------------------------------------
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF748078),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
