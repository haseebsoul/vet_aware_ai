import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Doctor profile-photo handling — the same zero-paid pattern as pet
/// photos (`PetImageService`): the image is downscaled/re-encoded on
/// device and stored as compressed base64 in Firestore, because
/// Firebase Storage needs the paid Blaze plan.
///
/// The cap is deliberately tighter than the pet cap (560 KiB): a doctor
/// document is read by every signed-in user browsing the directory, so
/// the photo stays avatar-sized. [maxPhotoBytes] of JPEG becomes at most
/// [maxBase64Length] base64 characters, which `firestore.rules`
/// enforces server-side on `doctors/{uid}.photoBase64`.
class DoctorPhotoService {
  DoctorPhotoService._();

  /// Max size of the compressed JPEG bytes.
  static const int maxPhotoBytes = 180 * 1024;

  /// Max length of the base64 string stored in Firestore
  /// (ceil(maxPhotoBytes / 3) * 4). Mirrored in firestore.rules.
  static const int maxBase64Length = 245760;

  /// Ownership gate, kept pure for unit tests: only the signed-in doctor
  /// themself may set/remove the photo on `doctors/{doctorId}`. The
  /// Firestore rule (`isSelf(doctorId)`) enforces the same server-side.
  static bool canEditPhoto({String? currentUid, required String doctorId}) =>
      currentUid != null && currentUid.isNotEmpty && currentUid == doctorId;

  /// True when [encoded] is a plausibly-sized stored photo string.
  static bool isWithinLimit(String? encoded) =>
      encoded != null &&
      encoded.isNotEmpty &&
      encoded.length <= maxBase64Length;

  /// Compress [sourceBytes] to an avatar-sized JPEG within
  /// [maxPhotoBytes]. Throws [FormatException] for empty / non-image /
  /// irreducible input, mirroring `PetImageService`.
  static Uint8List compressForFirestore(Uint8List sourceBytes) {
    if (sourceBytes.isEmpty) {
      throw const FormatException('The selected image is empty.');
    }
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const FormatException(
        'The selected file is not a supported image.',
      );
    }
    final oriented = img.bakeOrientation(decoded);
    // Centre-crop to a square so avatars never distort, then step the
    // size/quality down until the JPEG fits the cap.
    final side = oriented.width < oriented.height
        ? oriented.width
        : oriented.height;
    final square = img.copyCrop(
      oriented,
      x: (oriented.width - side) ~/ 2,
      y: (oriented.height - side) ~/ 2,
      width: side,
      height: side,
    );
    for (final dimension in [512, 448, 384, 320, 256]) {
      if (dimension > side && dimension != 256) continue;
      final resized = dimension >= side
          ? square
          : img.copyResize(
              square,
              width: dimension,
              height: dimension,
              interpolation: img.Interpolation.average,
            );
      for (final quality in [80, 68, 56, 44, 34]) {
        final encoded = img.encodeJpg(resized, quality: quality);
        if (encoded.length <= maxPhotoBytes) {
          return Uint8List.fromList(encoded);
        }
      }
    }
    throw const FormatException(
      'This photo could not be reduced enough to save. '
      'Please choose a smaller photo.',
    );
  }

  /// Compress + base64-encode, asserting the stored-string cap.
  static String encodeForFirestore(Uint8List sourceBytes) {
    final encoded = base64Encode(compressForFirestore(sourceBytes));
    if (encoded.length > maxBase64Length) {
      throw const FormatException(
        'This photo is too large to save. Please choose a smaller photo.',
      );
    }
    return encoded;
  }

  /// Decode a stored photo string; null for absent/oversized/corrupt
  /// values so a bad document can never break the directory list.
  static Uint8List? tryDecode(String? encoded) {
    if (!isWithinLimit(encoded)) return null;
    try {
      final bytes = base64Decode(encoded!);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }
}
