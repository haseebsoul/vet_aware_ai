import 'dart:typed_data';

import 'package:image/image.dart' as img;

// Firestore documents are limited to 1 MiB. Keep the encoded photo small
// enough that Base64 plus the remaining pet fields stays below that limit.
class PetImageService {
  PetImageService._();

  static const int maxEncodedBytes = 560 * 1024;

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
    final longestSide = oriented.width > oriented.height
        ? oriented.width
        : oriented.height;
    final targetDimensions = [
      1000,
      850,
      700,
      560,
    ].where((dimension) => dimension < longestSide).toList();

    // Do not enlarge small images; only downscale when the source is larger.
    if (targetDimensions.isEmpty) {
      targetDimensions.add(longestSide);
    }

    for (final dimension in targetDimensions) {
      final resized = img.copyResize(
        oriented,
        width: oriented.width >= oriented.height ? dimension : null,
        height: oriented.height > oriented.width ? dimension : null,
        interpolation: img.Interpolation.average,
      );

      for (final quality in [72, 60, 48, 38]) {
        final encoded = img.encodeJpg(resized, quality: quality);
        if (encoded.length <= maxEncodedBytes) {
          return Uint8List.fromList(encoded);
        }
      }
    }

    throw const FormatException(
      'This photo could not be reduced enough to save. Please choose a smaller photo.',
    );
  }
}
