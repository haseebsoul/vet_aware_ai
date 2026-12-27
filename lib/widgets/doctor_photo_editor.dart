import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/registered_doctor.dart';
import '../design_system/motion.dart';
import '../services/doctor_repository.dart';
import '../theme/app_theme.dart';
import 'doctor_avatar.dart';

/// "Your profile photo" editor for a registered doctor — shown only
/// on the doctor's own profile/dashboard. Picking a photo compresses
/// it on-device and stores capped base64 on `doctors/{uid}`
/// (DoctorRepository.saveOwnPhoto, ownership-checked client + rules).
/// Removing it falls back to the illustrative avatar. Uploading a
/// photo never changes verification status.
class DoctorPhotoEditor extends StatefulWidget {
  final RegisteredDoctor doctor;

  /// Called with the updated doctor after a save/remove succeeds.
  final ValueChanged<RegisteredDoctor>? onChanged;

  const DoctorPhotoEditor({super.key, required this.doctor, this.onChanged});

  @override
  State<DoctorPhotoEditor> createState() => _DoctorPhotoEditorState();
}

class _DoctorPhotoEditorState extends State<DoctorPhotoEditor> {
  late RegisteredDoctor _doctor = widget.doctor;
  bool _busy = false;

  @override
  void didUpdateWidget(DoctorPhotoEditor old) {
    super.didUpdateWidget(old);
    if (old.doctor.photoBase64 != widget.doctor.photoBase64 && !_busy) {
      _doctor = widget.doctor;
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pick() async {
    if (_busy) return;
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
                'Profile photo',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: sheetContext.palette.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Shown on your VetAware doctor profile. It is '
                'compressed on this device before saving.',
                style: TextStyle(color: sheetContext.palette.muted),
              ),
              const SizedBox(height: 14),
              _sourceTile(
                sheetContext,
                icon: Icons.photo_camera_outlined,
                title: 'Take a photo',
                source: ImageSource.camera,
              ),
              const SizedBox(height: 10),
              _sourceTile(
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
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final picked = await ImagePicker().pickImage(source: source);
      if (picked == null) return; // cancelled picker: nothing changes
      final bytes = await picked.readAsBytes();
      final encoded = await DoctorRepository.saveOwnPhoto(
        doctorId: _doctor.id,
        sourceBytes: bytes,
      );
      if (!mounted) return;
      setState(() => _doctor = _doctor.copyWith(photoBase64: encoded));
      widget.onChanged?.call(_doctor);
      _snack('Profile photo saved.');
    } on FormatException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Profile photo could not be saved. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await DoctorRepository.removeOwnPhoto(doctorId: _doctor.id);
      if (!mounted) return;
      setState(() => _doctor = _doctor.copyWith(clearPhoto: true));
      widget.onChanged?.call(_doctor);
      _snack('Profile photo removed.');
    } catch (_) {
      _snack('Profile photo could not be removed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _sourceTile(
    BuildContext sheetContext, {
    required IconData icon,
    required String title,
    required ImageSource source,
  }) {
    final p = sheetContext.palette;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.pop(sheetContext, source),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: p.primaryDeep, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasPhoto = _doctor.hasPhoto;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                DoctorPhotoAvatar(
                  seed: _doctor.id,
                  initials: _doctor.initials,
                  photoBytes: _doctor.photoBytes,
                  size: 76,
                ),
                if (_doctor.verified)
                  const Positioned(
                    right: -4,
                    bottom: -4,
                    child: VerifiedBadge(compact: true),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile photo',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasPhoto
                        ? 'This photo is shown on your public doctor '
                              'profile.'
                        : 'No photo yet — owners see an illustrative '
                              'avatar. Add your own photo so they can '
                              'recognise you.',
                    style: TextStyle(color: p.muted, height: 1.35),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      PressScale(
                        child: FilledButton.icon(
                          onPressed: _busy ? null : _pick,
                          icon: _busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 18,
                                ),
                          label: Text(
                            hasPhoto ? 'Change photo' : 'Upload photo',
                          ),
                        ),
                      ),
                      if (hasPhoto)
                        PressScale(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : _remove,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Remove'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
