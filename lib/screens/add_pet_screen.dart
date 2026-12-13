import 'dart:ui' show Radius, Size;
import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/bottom_nav_bar.dart';

class AddPetScreen extends StatelessWidget {
  const AddPetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppMetrics.contentMaxWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Back to My Pets',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Add a companion',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    'A new friend,\na new chapter.',
                    style: AppTypography.displayMedium.copyWith(
                      color: AppColors.ink,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Text(
                      'Create a simple profile for your pet. You can keep '
                      'their basic details and care notes together.',
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _featureBullet(
                    icon: Icons.photo_camera_outlined,
                    title: 'A familiar face',
                    subtitle: 'Start with a profile image and update it later.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _featureBullet(
                    icon: Icons.health_and_safety_outlined,
                    title: 'Care details in one place',
                    subtitle: 'Keep their age, breed, and health notes close.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _featureBullet(
                    icon: Icons.event_available_outlined,
                    title: 'Ready for their next visit',
                    subtitle: 'Build a profile you can refer to as they grow.',
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openFormSheet(context),
                      icon: const Icon(Icons.pets_rounded),
                      label: const Text('Add Pet'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(
                          0,
                          AppMetrics.buttonHeightLarge,
                        ),
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        textStyle: AppTypography.labelLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    child: Image.asset(
                      'assets/images/pet_care_hero.png',
                      width: double.infinity,
                      height: 220,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(activeIndex: 1),
    );
  }

  Widget _featureBullet({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: AppMetrics.avatarMedium,
          height: AppMetrics.avatarMedium,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
            size: AppMetrics.iconDefault,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleSmall.copyWith(
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openFormSheet(BuildContext context) async {
    final newPet = await showModalBottomSheet<Pet>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.transparent,
      barrierColor: AppColors.ink.withValues(alpha: 0.48),
      builder: (context) => const _AddPetSheet(),
    );

    if (newPet != null && context.mounted) {
      Navigator.pop(context, newPet);
    }
  }
}

class _AddPetSheet extends StatefulWidget {
  const _AddPetSheet();

  @override
  State<_AddPetSheet> createState() => _AddPetSheetState();
}

class _AddPetSheetState extends State<_AddPetSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _savePet() {
    if (!_formKey.currentState!.validate()) return;

    final pet = Pet(
      name: _nameController.text.trim(),
      breed: _breedController.text.trim(),
      age: int.parse(_ageController.text.trim()),
      imagePath: 'assets/images/pet_care_hero.png',
      isVaccinated: false,
      notes: _notesController.text.trim(),
    );

    Navigator.pop(context, pet);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.dialog),
          ),
          border: Border(
            top: BorderSide(color: AppColors.border),
            left: BorderSide(color: AppColors.border),
            right: BorderSide(color: AppColors.border),
          ),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: AppMetrics.avatarMedium,
                    height: AppSpacing.xxs,
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Container(
                      width: AppMetrics.avatarMedium,
                      height: AppMetrics.avatarMedium,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: const Icon(
                        Icons.pets_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New pet details',
                            style: AppTypography.headlineSmall.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            'Add a few details to get started.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        color: AppColors.primary,
                        size: AppMetrics.iconLarge,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'A default photo will be used for now.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                _fieldLabel('Pet name'),
                const SizedBox(height: AppSpacing.xs),
                _inputField(
                  controller: _nameController,
                  hint: "Enter your pet's name",
                  icon: Icons.pets_outlined,
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Please enter your pet name.'
                          : null,
                ),
                const SizedBox(height: AppSpacing.md),
                _fieldLabel('Breed'),
                const SizedBox(height: AppSpacing.xs),
                _inputField(
                  controller: _breedController,
                  hint: 'e.g. Labrador, Persian Cat',
                  icon: Icons.category_outlined,
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Please enter the breed.'
                          : null,
                ),
                const SizedBox(height: AppSpacing.md),
                _fieldLabel('Age'),
                const SizedBox(height: AppSpacing.xs),
                _inputField(
                  controller: _ageController,
                  hint: 'Age in years (0–30)',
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
                const SizedBox(height: AppSpacing.md),
                _fieldLabel('Notes (optional)'),
                const SizedBox(height: AppSpacing.xs),
                _inputField(
                  controller: _notesController,
                  hint: 'Any helpful details about your pet...',
                  icon: Icons.notes_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _savePet,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Save Pet'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(
                        0,
                        AppMetrics.buttonHeightLarge,
                      ),
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      textStyle: AppTypography.labelLarge,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: AppTypography.labelMedium.copyWith(
        color: AppColors.ink,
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
      style: AppTypography.bodyMedium.copyWith(
        color: AppColors.ink,
      ),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(
          icon,
          color: AppColors.iconMuted,
          size: AppMetrics.iconDefault,
        ),
        filled: true,
        fillColor: AppColors.fieldSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: AppMetrics.borderWidthFocused,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: AppMetrics.borderWidthFocused,
          ),
        ),
      ),
    );
  }
}
