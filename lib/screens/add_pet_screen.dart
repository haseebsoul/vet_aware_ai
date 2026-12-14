
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/bottom_nav_bar.dart';
import '../models/pet.dart';
import '../services/pet_image_service.dart';

typedef PetImageBytesPicker = Future<Uint8List?> Function();

class AddPetScreen extends StatelessWidget {
  final PetImageBytesPicker? pickImageBytes;
  final Pet? initialPet;

  const AddPetScreen({
    super.key,
    this.pickImageBytes,
    this.initialPet,
  });

  static const Color cream = Color(0xFFF7FAFC);
  static const Color darkText = Color(0xFF243447);
  static const Color greyText = Color(0xFF65758B);
  static const Color teal = Color(0xFF16B8A6);
  static const Color pink = Color(0xFFEAF0F5);

  @override
  Widget build(BuildContext context) {
    return VetAwareUiScope(child: Scaffold(
      backgroundColor: cream,

      // The body receives only the space above the bottom navigation.
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              // TOP SECTION
              Expanded(
                flex: 6,
                child: SafeArea(
                  bottom: false,
                  child: Stack(
                    children: [
                      // Decorative background circle.
                      Positioned(
                        top: -100,
                        right: -80,
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: pink.withValues(alpha: 0.7),
                          ),
                        ),
                      ),

                      // Scrollable content prevents vertical overflow.
                      SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          24, 16, 24, 24,
                        ),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) {
                            return Opacity(
                              opacity: value,
                              child: Transform.translate(
                                offset: Offset(0, 18 * (1 - value)),
                                child: child,
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // HEADER
                              Row(
                                children: [
                                  Material(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    elevation: 2,
                                    shadowColor:
                                        Colors.black.withValues(alpha: 0.05),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => Navigator.pop(context),
                                      child: const SizedBox(
                                        width: 46,
                                        height: 46,
                                        child: Icon(
                                          Icons.arrow_back_rounded,
                                          color: darkText,
                                          size: 21,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Text(
                                    initialPet == null ? 'Add New Pet' : 'Edit Pet',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: darkText,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 30),

                              // MAIN HEADING
                              const Text(
                                'Bring a new',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w500,
                                  color: darkText,
                                  height: 1.05,
                                  letterSpacing: -1,
                                ),
                              ),

                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Flexible(
                                    child: Text(
                                      'friend home',
                                      style: TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w800,
                                        color: darkText,
                                        height: 1.05,
                                        letterSpacing: -1,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 8),
                                    child: Icon(
                                      Icons.favorite,
                                      color: teal,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // DESCRIPTION
                              const Text(
                                "Add your pet's details, photos, and health "
                                "records. We'll keep everything organized.",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: greyText,
                                  height: 1.55,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 22),

                              // FEATURE ROWS
                              _featureBullet(
                                Icons.photo_camera_outlined,
                                'Upload photos',
                                'Show your pet at their best.',
                              ),

                              const SizedBox(height: 12),

                              _featureBullet(
                                Icons.medical_information_outlined,
                                'Track health',
                                'Vaccines, checkups, notes — in one.',
                              ),

                              const SizedBox(height: 12),

                              _featureBullet(
                                Icons.notifications_active_outlined,
                                'Smart reminders',
                                'Never miss a vet visit.',
                              ),

                              const SizedBox(height: 24),

                              // ADD PET BUTTON
                              SizedBox(
                                height: 56,
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => _openFormSheet(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: teal,
                                    foregroundColor: Colors.white,
                                    elevation: 6,
                                    shadowColor:
                                        teal.withValues(alpha: 0.35),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(29),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.pets, size: 20),
                                      SizedBox(width: 10),
                                      Text(
                                        'Add Pet',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // BOTTOM IMAGE SECTION
              Expanded(
                flex: 5,
                child: SizedBox(
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOut,
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value,
                        child: child,
                      );
                    },
                    child: Image.asset(
                      'assets/images/pet_care_hero.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      width: double.infinity,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),

      // Keep the Pets tab selected.
      bottomNavigationBar: const BottomNavBar(activeIndex: 1),
    ));
  }

  // FEATURE ROW
  Widget _featureBullet(
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: teal.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: teal,
            size: 19,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: greyText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // OPEN ADD PET FORM
  Future<void> _openFormSheet(BuildContext context) async {
    final newPet = await showModalBottomSheet<Pet>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (context) => _AddPetSheet(
        pickImageBytes: pickImageBytes,
        initialPet: initialPet,
      ),
    );

    if (newPet != null && context.mounted) {
      Navigator.pop(context, newPet);
    }
  }
}

// =====================================================
// ADD PET FORM SHEET
// =====================================================

class _AddPetSheet extends StatefulWidget {
  final PetImageBytesPicker? pickImageBytes;
  final Pet? initialPet;

  const _AddPetSheet({this.pickImageBytes, this.initialPet});

  @override
  State<_AddPetSheet> createState() => _AddPetSheetState();
}

class _AddPetSheetState extends State<_AddPetSheet> {
  static const Color darkText = Color(0xFF243447);
  static const Color greyText = Color(0xFF65758B);
  static const Color teal = Color(0xFF16B8A6);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _notesController = TextEditingController();
  Uint8List? _selectedImageBytes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final pet = widget.initialPet;
    if (pet != null) {
      _nameController.text = pet.name;
      _breedController.text = pet.breed;
      _ageController.text = pet.age.toString();
      _notesController.text = pet.notes;
      _selectedImageBytes = pet.imageBytes;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPetImage() async {
    try {
      Uint8List? imageBytes;

      // Tests can inject image bytes without opening a device picker.
      if (widget.pickImageBytes != null) {
        imageBytes = await widget.pickImageBytes!();
      } else {
        final source = await showModalBottomSheet<ImageSource>(
          context: context,
          builder: (sheetContext) => SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take a photo'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );

        if (source == null) return;
        final pickedImage = await ImagePicker().pickImage(
          source: source,
          imageQuality: 90,
          maxWidth: 2000,
          maxHeight: 2000,
        );

        if (pickedImage == null) return;
        imageBytes = await pickedImage.readAsBytes();
      }

      if (imageBytes == null) return;
      final compressed = PetImageService.compressForFirestore(imageBytes);

      if (!mounted) return;
      setState(() => _selectedImageBytes = compressed);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo compressed and ready to save.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not use this photo: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _savePet() {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final existing = widget.initialPet;
    final pet = Pet(
      id: existing?.id,
      name: _nameController.text.trim(),
      breed: _breedController.text.trim(),
      age: int.parse(_ageController.text.trim()),
      imagePath: existing?.imagePath ?? 'assets/images/pet_care_hero.png',
      imageBytes: _selectedImageBytes,
      isVaccinated: existing?.isVaccinated ?? false,
      isFavorite: existing?.isFavorite ?? false,
      notes: _notesController.text.trim(),
    );

    // The parent screen writes this entity to Firestore.
    Navigator.pop(context, pet);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.88,
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            decoration: const BoxDecoration(
              color: Color(0xF2FFFEFA),
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: teal,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: teal.withValues(alpha: 0.3),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.pets_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.initialPet == null ? 'Add New Pet' : 'Edit Pet',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: darkText,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.initialPet == null
                                    ? "Fill in your pet's details."
                                    : "Update your pet's details.",
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: greyText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: teal.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_selectedImageBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(
                                _selectedImageBytes!,
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    height: 100,
                                    color: teal.withValues(alpha: 0.12),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                      color: teal,
                                      size: 34,
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _pickPetImage,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              _selectedImageBytes == null
                                  ? 'Choose photo from camera or gallery'
                                  : 'Change photo',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: teal,
                              side: BorderSide(
                                color: teal.withValues(alpha: 0.7),
                              ),
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _selectedImageBytes == null
                                ? 'Images are compressed before saving to your private pet record.'
                                : 'Photo selected — tap to change',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: greyText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _label('Pet Name'),
                    const SizedBox(height: 6),
                    _inputField(
                      controller: _nameController,
                      hint: "Enter pet's name",
                      icon: Icons.pets_outlined,
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'Please enter your pet name.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _label('Breed'),
                    const SizedBox(height: 6),
                    _inputField(
                      controller: _breedController,
                      hint: 'e.g., Labrador, Persian Cat',
                      icon: Icons.category_outlined,
                      validator: (value) => value == null || value.trim().isEmpty
                          ? 'Please enter the breed.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _label('Age'),
                    const SizedBox(height: 6),
                    _inputField(
                      controller: _ageController,
                      hint: 'Enter age in years (0–30)',
                      icon: Icons.cake_outlined,
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final age = int.tryParse(value?.trim() ?? '');
                        if (age == null) return 'Enter a whole number.';
                        if (age < 0 || age > 30) {
                          return 'Age must be between 0 and 30.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _label('Notes (optional)'),
                    const SizedBox(height: 6),
                    _inputField(
                      controller: _notesController,
                      hint: 'Any special notes about your pet...',
                      icon: Icons.notes_outlined,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _savePet,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teal,
                          foregroundColor: Colors.white,
                          elevation: 6,
                          shadowColor: teal.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(29),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_rounded, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              widget.initialPet == null ? 'Save Pet' : 'Save Changes',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: darkText,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
        color: darkText,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: greyText,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 6, right: 8),
          child: Icon(icon, color: teal, size: 20),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 46,
          minHeight: 46,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.black.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: teal, width: 1.5),
        ),
      ),
    );
  }
}
