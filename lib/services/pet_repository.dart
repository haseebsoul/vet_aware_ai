import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/pet.dart';

class PetRepositoryException implements Exception {
  final String message;
  const PetRepositoryException(this.message);
  @override
  String toString() => message;
}

/// All pet operations are scoped to users/{uid}/pets — owner isolation is
/// enforced here and again by firestore.rules.
class PetRepository {
  PetRepository._();
  static final PetRepository instance = PetRepository._();

  String get _uid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw const PetRepositoryException(
        'Your session has expired. Please sign in again.',
      );
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _userPets => FirebaseFirestore
      .instance
      .collection('users')
      .doc(_uid)
      .collection('pets');

  static bool matchesQuery(Pet pet, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return pet.name.toLowerCase().contains(q) ||
        pet.breed.toLowerCase().contains(q) ||
        pet.species.toLowerCase().contains(q) ||
        pet.notes.toLowerCase().contains(q);
  }

  static List<Pet> filterAndSort(List<Pet> pets, String query) {
    final result = pets.where((p) => matchesQuery(p, query)).toList()
      ..sort((a, b) {
        if (a.isFavourite != b.isFavourite) return a.isFavourite ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return result;
  }

  Stream<List<Pet>> watchPets({String searchQuery = ''}) {
    late final CollectionReference<Map<String, dynamic>> ref;
    try {
      ref = _userPets;
    } on PetRepositoryException catch (e) {
      return Stream.error(e);
    }
    return ref
        .snapshots()
        .map((snapshot) {
          final pets = snapshot.docs
              .map((doc) => Pet.fromMap(doc.data(), id: doc.id))
              // Defence in depth: never surface another owner's record.
              .where((p) => p.ownerId.isEmpty || p.ownerId == _uid)
              .toList();
          return filterAndSort(pets, searchQuery);
        })
        .handleError((Object e) {
          throw PetRepositoryException(_friendly(e));
        });
  }

  Future<List<Pet>> getPetsOnce() async {
    try {
      final snapshot = await _userPets.get();
      return filterAndSort(
        snapshot.docs.map((d) => Pet.fromMap(d.data(), id: d.id)).toList(),
        '',
      );
    } catch (e) {
      throw PetRepositoryException(_friendly(e));
    }
  }

  Future<String> addPet(Pet pet) async {
    try {
      final now = DateTime.now().toUtc();
      final doc = _userPets.doc();
      final toSave = pet.copyWith(
        id: doc.id,
        ownerId: _uid,
        createdAt: pet.createdAt ?? now,
        updatedAt: now,
      );
      await doc.set(toSave.toMap());
      return doc.id;
    } catch (e) {
      throw PetRepositoryException(_friendly(e));
    }
  }

  Future<void> updatePet(Pet pet) async {
    final id = pet.id;
    if (id == null || id.isEmpty) {
      throw const PetRepositoryException(
        'This pet is missing its document ID.',
      );
    }
    try {
      final toSave = pet.copyWith(
        ownerId: _uid,
        updatedAt: DateTime.now().toUtc(),
      );
      await _userPets.doc(id).update(toSave.toMap());
    } catch (e) {
      throw PetRepositoryException(_friendly(e));
    }
  }

  Future<void> setFavourite(Pet pet, bool value) =>
      updatePet(pet.copyWith(isFavourite: value));

  Future<void> deletePet(String id) async {
    if (id.isEmpty) {
      throw const PetRepositoryException(
        'This pet is missing its document ID.',
      );
    }
    try {
      await _userPets.doc(id).delete();
    } catch (e) {
      throw PetRepositoryException(_friendly(e));
    }
  }

  String _friendly(Object e) {
    if (e is PetRepositoryException) return e.message;
    if (e is FirebaseException) {
      return switch (e.code) {
        'permission-denied' =>
          'You do not have permission to access these pets.',
        'unavailable' =>
          'Network unavailable. Check your connection and retry.',
        'not-found' => 'This pet record no longer exists.',
        _ => 'Could not complete that action. Please try again.',
      };
    }
    return 'Could not complete that action. Please try again.';
  }
}
