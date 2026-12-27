import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'doctor_photo_service.dart';
import 'firebase_auth_service.dart';

/// Owner/admin profile photo: compressed base64 in `users/{uid}`
/// (zero-paid, same pattern as doctor photos). [photo] drives every
/// avatar icon in the app so an upload shows immediately everywhere.
class ProfilePhotoService {
  ProfilePhotoService._();

  static final ValueNotifier<String?> photo = ValueNotifier<String?>(null);
  static String? _loadedUid;

  static Future<void> ensureLoaded() async {
    final uid = FirebaseAuthService.uid;
    if (uid == null) {
      photo.value = null;
      _loadedUid = null;
      return;
    }
    if (_loadedUid == uid) return;
    _loadedUid = uid;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final value = doc.data()?['photoBase64'];
      photo.value = value is String && value.isNotEmpty ? value : null;
    } catch (_) {
      // Offline/no doc: initials fallback stays.
    }
  }

  /// Pick, compress and save. Returns true when a photo was saved.
  static Future<bool> pickAndSave(ImageSource source) async {
    final uid = FirebaseAuthService.uid;
    if (uid == null) throw StateError('Sign in to add a profile photo.');
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) return false;
    final bytes = await picked.readAsBytes();
    final encoded = base64Encode(
      DoctorPhotoService.compressForFirestore(bytes),
    );
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'photoBase64': encoded,
    }, SetOptions(merge: true));
    _loadedUid = uid;
    photo.value = encoded;
    return true;
  }

  static Future<void> remove() async {
    final uid = FirebaseAuthService.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'photoBase64': FieldValue.delete(),
    }, SetOptions(merge: true));
    photo.value = null;
  }
}
