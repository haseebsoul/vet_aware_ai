import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/pet.dart';

// All pet operations are scoped to the authenticated Firebase user.
class PetRepository {
  PetRepository._();

  static final PetRepository instance = PetRepository._();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _userPets {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Please sign in before accessing your pets.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('pets');
  }

  String get _currentUid {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('Your session has expired. Please sign in again.');
    }
    return uid;
  }

  // Realtime read. Search is performed against pet records returned by Firestore.
  Stream<List<Pet>> watchPets({String searchQuery = ''}) {
    final query = searchQuery.trim().toLowerCase();
    return _userPets.snapshots().map((snapshot) {
      final pets = snapshot.docs
          .map((doc) => Pet.fromMap(doc.data(), id: doc.id))
          .where((pet) {
        if (query.isEmpty) return true;
        return pet.name.toLowerCase().contains(query) ||
            pet.breed.toLowerCase().contains(query) ||
            pet.notes.toLowerCase().contains(query);
      }).toList();

      pets.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return pets;
    });
  }

  Future<List<Pet>> getPetsOnce() async {
    final snapshot = await _userPets.get();
    final pets = snapshot.docs
        .map((doc) => Pet.fromMap(doc.data(), id: doc.id))
        .toList();
    pets.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return pets;
  }

  Future<String> addPet(Pet pet) async {
    final uid = _currentUid;
    final document = _userPets.doc();
    final data = pet.toMap()
      ..['ownerUid'] = uid
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await document.set(data);
    return document.id;
  }

  Future<void> updatePet(Pet pet) async {
    final id = pet.id;
    if (id == null || id.isEmpty) {
      throw ArgumentError('This pet is missing its Firestore document ID.');
    }

    final data = pet.toMap()
      ..['ownerUid'] = _currentUid
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _userPets.doc(id).update(data);
  }

  Future<void> deletePet(String id) async {
    if (id.isEmpty) {
      throw ArgumentError('This pet is missing its Firestore document ID.');
    }
    final uid = _currentUid;
    final petRef = _userPets.doc(id);
    final health = await petRef.collection('healthRecords').limit(1).get();
    final checks = await petRef.collection('healthAssessments').limit(1).get();
    final reminders = await _firestore.collection('users').doc(uid).collection('reminders').where('petId', isEqualTo: id).limit(1).get();
    final appointments = await _firestore.collection('appointments').where('ownerUid', isEqualTo: uid).get();
    final hasAppointment = appointments.docs.any((d) => d.data()['petId'] == id);
    if (health.docs.isNotEmpty || checks.docs.isNotEmpty || reminders.docs.isNotEmpty || hasAppointment) {
      throw StateError('This pet has health history, reminders, or appointment records. Keep the pet profile so that history stays linked.');
    }
    await petRef.delete();
  }

  Future<void> setFavorite(String id, bool value) => _userPets.doc(id).update({'isFavorite': value, 'updatedAt': FieldValue.serverTimestamp()});

  Future<Pet?> findPetByName(String name) async {
    final normalizedName = name.trim().toLowerCase();
    if (normalizedName.isEmpty) return null;

    final snapshot = await _userPets
        .where('nameLower', isEqualTo: normalizedName)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return Pet.fromMap(doc.data(), id: doc.id);
  }
}
