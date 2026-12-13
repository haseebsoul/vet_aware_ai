import 'package:flutter/material.dart';

import '../models/pet.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/fieldnote_widgets.dart';

class AddPetScreen extends StatelessWidget {
  const AddPetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          final content = _registrationOverview(context, wide);
          if (!wide) return content;
          return Row(
            children: [
              TrailDock(
                currentIndex: 1,
                onTabSelected: (index) => _goToSection(context, index),
              ),
              Expanded(child: content),
            ],
          );
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          return constraints.maxWidth >= AppMetrics.wideBreakpoint
              ? const SizedBox.shrink()
              : const BottomNavBar(activeIndex: 1);
        },
      ),
    );
  }

  Widget _registrationOverview(BuildContext context, bool wide) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          wide ? AppSpacing.xxxl : AppSpacing.lg,
          AppSpacing.lg,
          wide ? AppSpacing.xxxl : AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppMetrics.contentMaxWidth,
            ),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: _intro(context, wide)),
                      const SizedBox(width: AppSpacing.xxxl),
                      Expanded(child: _registrationPanel(context)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _backButton(context),
                      const SizedBox(height: AppSpacing.lg),
                      _intro(context, wide),
                      const SizedBox(height: AppSpacing.xl),
                      _registrationPanel(context),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context, bool wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wide) _backButton(context),
        if (wide) const SizedBox(height: AppSpacing.xl),
        const FieldnoteEyebrow('Companion setup', number: '09'),
        const SizedBox(height: AppSpacing.md),
        Text(
          'A new friend,\na fresh chapter.',
          style: (wide
                  ? AppTypography.displayLarge
                  : AppTypography.displayMedium)
              .copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Start with the essentials. You can keep their care details '
          'together as your companion grows.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: FieldnoteArtwork(
            icon: Icons.pets_rounded,
            label: 'New pet registration illustration',
            size: wide ? 250 : 164,
          ),
        ),
      ],
    );
  }

  Widget _backButton(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Go back',
      child: IconButton(
        onPressed: () => Navigator.pop(context),
        constraints: const BoxConstraints(
          minWidth: AppMetrics.touchTargetMinimum,
          minHeight: AppMetrics.touchTargetMinimum,
        ),
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.border),
        ),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
    );
  }

  Widget _registrationPanel(BuildContext context) {
    return FieldnotePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Your new companion'),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Create a pet record',
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Add a name, breed, and age to begin their profile.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _SetupStep(
            number: '01',
            title: 'Basic information',
            detail: 'Name, breed and age',
          ),
          const SizedBox(height: AppSpacing.md),
          const _SetupStep(
            number: '02',
            title: 'Personal notes',
            detail: 'Optional details to remember',
          ),
          const SizedBox(height: AppSpacing.xl),
          FieldnoteAction(
            label: 'Add Pet',
            icon: Icons.add_rounded,
            onPressed: () => _openFormSheet(context),
          ),
        ],
      ),
    );
  }

  Future<void> _openFormSheet(BuildContext context) async {
    final newPet = await showModalBottomSheet<Pet>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.xl),
        ),
      ),
      builder: (context) => const _AddPetFormSheet(),
    );

    // Pass the typed result through this screen to the My Pets route.
    if (!context.mounted || newPet == null) return;
    Navigator.pop(context, newPet);
  }

  void _goToSection(BuildContext context, int index) {
    const routes = ['/home', '/pets', '/check', '/learn', '/profile'];
    Navigator.pushReplacementNamed(context, routes[index]);
  }
}

class _SetupStep extends StatelessWidget {
  final String number;
  final String title;
  final String detail;

  const _SetupStep({
    required this.number,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.citronWash,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.ink,
            ),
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
              Text(
                detail,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddPetFormSheet extends StatefulWidget {
  const _AddPetFormSheet();

  @override
  State<_AddPetFormSheet> createState() => _AddPetFormSheetState();
}

class _AddPetFormSheetState extends State<_AddPetFormSheet> {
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
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          margin: const EdgeInsets.only(
                            bottom: AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.borderStrong,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                      ),
                      const FieldnoteEyebrow('Pet record details'),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Add New Pet',
                        style: AppTypography.displaySmall.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        "Fill in your pet's details.",
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _label('Pet Name'),
                      const SizedBox(height: AppSpacing.xs),
                      _inputField(
                        controller: _nameController,
                        hint: "Enter pet's name",
                        icon: Icons.pets_outlined,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Please enter your pet name.'
                                : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _label('Breed'),
                      const SizedBox(height: AppSpacing.xs),
                      _inputField(
                        controller: _breedController,
                        hint: 'e.g., Labrador, Persian Cat',
                        icon: Icons.category_outlined,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Please enter the breed.'
                                : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _label('Age'),
                      const SizedBox(height: AppSpacing.xs),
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
                      const SizedBox(height: AppSpacing.md),
                      _label('Notes (optional)'),
                      const SizedBox(height: AppSpacing.xs),
                      _inputField(
                        controller: _notesController,
                        hint: 'Any special notes about your pet...',
                        icon: Icons.notes_outlined,
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      FieldnoteAction(
                        label: 'Save Pet',
                        icon: Icons.check_rounded,
                        onPressed: _savePet,
                      ),
                    ],
                  ),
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
      style: AppTypography.labelLarge.copyWith(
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
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.inkSoft, size: 20),
      ),
    );
  }
}
