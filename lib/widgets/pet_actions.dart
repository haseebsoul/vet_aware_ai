import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';
import '../screens/add_pet_screen.dart';
import '../screens/pet_detail_screen.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';

typedef PetSaver = Future<void> Function(Pet pet);
typedef PetDeleter = Future<void> Function(Pet pet);

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Opens the add/edit form; on save persists via repository (or injected
/// saver in tests) and returns the saved pet.
Future<Pet?> openPetForm(
  BuildContext context, {
  Pet? initialPet,
  PetSaver? saver,
}) async {
  final result = await Navigator.of(context).push<Pet>(
    MaterialPageRoute<Pet>(
      builder: (_) => AddPetScreen(initialPet: initialPet),
    ),
  );
  if (result == null || !context.mounted) return null;
  try {
    if (saver != null) {
      await saver(result);
    } else if (initialPet == null) {
      final id = await PetRepository.instance.addPet(result);
      if (context.mounted) {
        showSnack(context, '${result.name} added to My Pets.');
      }
      return result.copyWith(id: id);
    } else {
      await PetRepository.instance.updatePet(result);
    }
    if (context.mounted) {
      showSnack(
        context,
        initialPet == null
            ? '${result.name} added.'
            : '${result.name} updated.',
      );
    }
    return result;
  } catch (e) {
    if (context.mounted) showSnack(context, e.toString());
    return null;
  }
}

Future<bool> confirmDeletePet(
  BuildContext context,
  Pet pet, {
  PetDeleter? deleter,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.palette.dangerSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: context.palette.danger,
          size: 28,
        ),
      ),
      title: Text(
        'Delete pet?',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: context.palette.ink,
        ),
      ),
      content: Text(
        'Remove ${pet.name} and its saved record from your account? This cannot be undone.',
        textAlign: TextAlign.center,
        style: TextStyle(color: context.palette.muted, height: 1.5),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: context.palette.danger,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  try {
    if (deleter != null) {
      await deleter(pet);
    } else {
      await PetRepository.instance.deletePet(pet.id ?? '');
    }
    if (context.mounted) showSnack(context, '${pet.name} deleted.');
    return true;
  } catch (e) {
    if (context.mounted) showSnack(context, e.toString());
    return false;
  }
}

void openPetDetail(
  BuildContext context,
  Pet pet, {
  List<Pet> allPets = const [],
  String? heroTag,
}) {
  Navigator.of(context).pushNamed(
    '/pet-profile',
    arguments: PetDetailArgs(pet: pet, allPets: allPets, heroTag: heroTag),
  );
}
