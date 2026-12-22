import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/pet.dart';
import '../services/pet_image_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/pet_image.dart';
import 'main_shell.dart';

/// Add / edit pet form. Returns the completed [Pet] to the caller, which
/// persists it. Cancelling the photo picker leaves the form untouched.
class AddPetScreen extends StatefulWidget {
  final Pet? initialPet;
  const AddPetScreen({super.key, this.initialPet});
  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialPet?.name ?? '');
  late final _breed = TextEditingController(
    text: widget.initialPet?.breed ?? '',
  );
  late final _age = TextEditingController(
    text: widget.initialPet?.age.toString() ?? '',
  );
  late final _weight = TextEditingController(
    text: widget.initialPet?.weightKg?.toString() ?? '',
  );
  late final _notes = TextEditingController(
    text: widget.initialPet?.notes ?? '',
  );
  late final _vaccineName = TextEditingController(
    text: widget.initialPet?.vaccinationRecords.firstOrNull?.name ?? '',
  );
  late final _vaccineClinic = TextEditingController(
    text: widget.initialPet?.vaccinationRecords.firstOrNull?.clinic ?? '',
  );

  late String _species = Pet.speciesOptions.contains(widget.initialPet?.species)
      ? widget.initialPet!.species
      : 'Dog';
  late String _gender = Pet.genderOptions.contains(widget.initialPet?.gender)
      ? widget.initialPet!.gender
      : 'Unknown';
  late VaccinationStatus _status =
      widget.initialPet?.vaccinationStatus ?? VaccinationStatus.unknown;
  DateTime? _dob;
  DateTime? _vaccineDate;
  DateTime? _vaccineNextDue;
  String _imagePath = '';
  Uint8List? _imageBytes;
  bool _picking = false;

  bool get _isEdit => widget.initialPet != null;

  @override
  void initState() {
    super.initState();
    _dob = widget.initialPet?.dateOfBirth;
    _vaccineDate = widget.initialPet?.vaccinationRecords.firstOrNull?.date;
    _vaccineNextDue =
        widget.initialPet?.vaccinationRecords.firstOrNull?.nextDue;
    _imagePath = widget.initialPet?.imagePath ?? '';
    _imageBytes = widget.initialPet?.imageBytes;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _breed,
      _age,
      _weight,
      _notes,
      _vaccineName,
      _vaccineClinic,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_picking) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add a photo',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 14),
              _photoSourceTile(
                sheetContext,
                icon: Icons.photo_camera_outlined,
                title: 'Take a photo',
                source: ImageSource.camera,
              ),
              const SizedBox(height: 10),
              _photoSourceTile(
                sheetContext,
                icon: Icons.photo_library_outlined,
                title: 'Choose from gallery',
                source: ImageSource.gallery,
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return; // cancelled: form preserved
    setState(() => _picking = true);
    try {
      final picked = await ImagePicker().pickImage(source: source);
      if (picked == null || !mounted) return; // cancelled picker
      final bytes = await picked.readAsBytes();
      final compressed = PetImageService.compressForFirestore(bytes);
      if (!mounted) return;
      setState(() {
        _imageBytes = compressed;
        _imagePath = '';
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Photo ready to save.')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not use this photo. $e')));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Widget _photoSourceTile(
    BuildContext sheetContext, {
    required IconData icon,
    required String title,
    required ImageSource source,
  }) {
    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        onTap: () => Navigator.pop(sheetContext, source),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: sheetContext.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: sheetContext.accentDeep, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: context.palette.ink,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.palette.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate({
    required DateTime? current,
    required ValueChanged<DateTime?> onPicked,
    bool allowFuture = false,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 40),
      lastDate: allowFuture ? DateTime(now.year + 5) : now,
    );
    if (picked != null && mounted) onPicked(picked);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = widget.initialPet;
    final records = <VaccinationRecord>[];
    if (_status == VaccinationStatus.vaccinated) {
      records.add(
        VaccinationRecord(
          name: _vaccineName.text.trim().isEmpty
              ? 'Vaccination'
              : _vaccineName.text.trim(),
          date: _vaccineDate,
          nextDue: _vaccineNextDue,
          clinic: _vaccineClinic.text.trim(),
          notes: existing?.vaccinationRecords.firstOrNull?.notes ?? '',
        ),
      );
      // Preserve any additional historical records untouched.
      if (existing != null && existing.vaccinationRecords.length > 1) {
        records.addAll(existing.vaccinationRecords.skip(1));
      }
    }
    final pet = Pet(
      id: existing?.id,
      ownerId: existing?.ownerId ?? '',
      name: _name.text.trim(),
      species: _species,
      breed: _breed.text.trim(),
      age: int.parse(_age.text.trim()),
      dateOfBirth: _dob,
      gender: _gender,
      weightKg: _weight.text.trim().isEmpty
          ? null
          : double.parse(_weight.text.trim()),
      imagePath: _imagePath,
      imageBytes: _imageBytes,
      notes: _notes.text.trim(),
      isFavourite: existing?.isFavourite ?? false,
      vaccinationStatus: _status,
      vaccinationRecords: records,
      createdAt: existing?.createdAt,
      updatedAt: existing?.updatedAt,
    );
    Navigator.pop(context, pet);
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: context.palette.ink,
        ),
      ),
    );
  }

  Widget _sectionHeading(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 16),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: context.palette.ink,
        ),
      ),
    );
  }

  /// Burgundy-selected choice chips (species / vaccination status).
  Widget _chipGroup<T>({
    required String label,
    required T value,
    required List<(T, String)> options,
    required ValueChanged<T> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldLabel(label),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (optionValue, optionLabel) in options)
                ChoiceChip(
                  label: Text(optionLabel),
                  selected: value == optionValue,
                  showCheckmark: false,
                  onSelected: (_) => onChanged(optionValue),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateField(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onPicked, {
    bool allowFuture = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: true,
        label: value == null
            ? '$label: not set'
            : '$label: ${formatDate(value)}',
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusField),
          onTap: () => _pickDate(
            current: value,
            onPicked: onPicked,
            allowFuture: allowFuture,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
            decoration: BoxDecoration(
              color: context.palette.fieldFill,
              borderRadius: BorderRadius.circular(AppTheme.radiusField),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: context.accentDeep,
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value == null
                        ? '$label: not set'
                        : '$label: ${formatDate(value)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: value == null
                          ? context.palette.muted
                          : context.palette.ink,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.palette.muted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = Pet(
      name: _name.text,
      breed: _breed.text,
      age: 0,
      imagePath: _imagePath,
      imageBytes: _imageBytes,
    );
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Pet' : 'Add Pet'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 1,
        onTabSelected: (i) => ShellNavigation.goToTab(context, i),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            10,
            AppTheme.screenPadding,
            120,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEdit
                      ? "Update your pet's details."
                      : 'Tell us about your pet.',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _isEdit
                      ? 'Keep their profile up to date.'
                      : 'Photos, basics and vaccination — all in one profile.',
                  style: TextStyle(
                    color: context.palette.muted,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: PetImage(
                        pet: preview,
                        width: double.infinity,
                        height: double.infinity,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPhoto,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: FilledButton.icon(
                        onPressed: _picking ? null : _pickImage,
                        icon: _picking
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.add_a_photo_outlined, size: 18),
                        label: Text(
                          _imageBytes == null && _imagePath.isEmpty
                              ? 'Add a photo'
                              : 'Change photo',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _fieldLabel('Or choose a preset image'),
                SizedBox(
                  height: 80,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: presetPetImages.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final path = presetPetImages[i];
                      final selected =
                          _imagePath == path && _imageBytes == null;
                      return Semantics(
                        button: true,
                        selected: selected,
                        label: 'Preset pet image ${i + 1}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusPhoto,
                          ),
                          onTap: () => setState(() {
                            _imagePath = path;
                            _imageBytes = null;
                          }),
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusPhoto,
                                  ),
                                  border: Border.all(
                                    color: selected
                                        ? context.accent
                                        : context.palette.border,
                                    width: selected ? 2.5 : 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.asset(
                                    path,
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 80,
                                      height: 80,
                                      color: context.accentSoft,
                                      child: const Icon(Icons.pets_rounded),
                                    ),
                                  ),
                                ),
                              ),
                              if (selected)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: context.accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                _sectionHeading('Basics'),
                AppTextField(
                  key: const Key('pet-name'),
                  label: 'Pet name',
                  icon: Icons.pets_rounded,
                  controller: _name,
                  validator: Validators.petName,
                  maxLength: Validators.maxNameLength,
                  textInputAction: TextInputAction.next,
                ),
                _chipGroup<String>(
                  label: 'Species',
                  value: _species,
                  options: [for (final s in Pet.speciesOptions) (s, s)],
                  onChanged: (v) => setState(() => _species = v),
                ),
                AppTextField(
                  key: const Key('pet-breed'),
                  label: 'Breed',
                  icon: Icons.badge_outlined,
                  controller: _breed,
                  validator: Validators.breed,
                  maxLength: Validators.maxBreedLength,
                  textInputAction: TextInputAction.next,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        key: const Key('pet-age'),
                        label: 'Age (years)',
                        icon: Icons.cake_outlined,
                        controller: _age,
                        validator: Validators.age,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        key: const Key('pet-weight'),
                        label: 'Weight (kg, optional)',
                        icon: Icons.monitor_weight_outlined,
                        controller: _weight,
                        validator: Validators.weightKg,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                  ],
                ),
                _fieldLabel('Gender'),
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: [
                      for (final g in Pet.genderOptions)
                        ButtonSegment<String>(
                          value: g,
                          label: Text(
                            g,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    selected: {_gender},
                    onSelectionChanged: (selection) =>
                        setState(() => _gender = selection.first),
                  ),
                ),
                _dateField(
                  'Date of birth (optional)',
                  _dob,
                  (d) => setState(() => _dob = d),
                ),
                _sectionHeading('Health'),
                _chipGroup<VaccinationStatus>(
                  label: 'Vaccination status',
                  value: _status,
                  options: [
                    for (final s in VaccinationStatus.values) (s, s.label),
                  ],
                  onChanged: (v) => setState(() => _status = v),
                ),
                if (_status == VaccinationStatus.vaccinated) ...[
                  AppTextField(
                    label: 'Vaccine name',
                    hint: 'e.g. Rabies',
                    icon: Icons.vaccines_outlined,
                    controller: _vaccineName,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                  ),
                  AppTextField(
                    label: 'Clinic (optional)',
                    icon: Icons.local_hospital_outlined,
                    controller: _vaccineClinic,
                    maxLength: 100,
                    textInputAction: TextInputAction.next,
                  ),
                  _dateField(
                    'Vaccination date',
                    _vaccineDate,
                    (d) => setState(() => _vaccineDate = d),
                  ),
                  _dateField(
                    'Next due date',
                    _vaccineNextDue,
                    (d) => setState(() => _vaccineNextDue = d),
                    allowFuture: true,
                  ),
                ],
                AppTextField(
                  key: const Key('pet-notes'),
                  label: 'Notes',
                  hint: 'Personality, diet, anything helpful',
                  icon: Icons.notes_rounded,
                  controller: _notes,
                  validator: Validators.notes,
                  maxLength: Validators.maxNotesLength,
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.maybePop(context),
                        child: const Text(
                          'Cancel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AppButton(
                        label: _isEdit ? 'Save Changes' : 'Save Pet',
                        icon: Icons.check_rounded,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
