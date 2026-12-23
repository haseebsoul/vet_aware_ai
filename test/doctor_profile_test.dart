import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:vet_aware_ai/data/doctor_directory.dart';
import 'package:vet_aware_ai/data/registered_doctor.dart';
import 'package:vet_aware_ai/screens/doctors_screen.dart';
import 'package:vet_aware_ai/services/doctor_photo_service.dart';
import 'package:vet_aware_ai/widgets/doctor_avatar.dart';

/// Slice A: doctor profile redesign.
/// - Unclaimed directory doctors get generated illustrative avatars
///   (never fake photos), labelled as such, source preserved.
/// - Registered doctors can upload their own photo: compressed
///   base64 in Firestore with size + ownership limits (client +
///   rules), verified badge only for admin-verified doctors.
void main() {
  Uint8List noisyJpeg(int w, int h) {
    final image = img.Image(width: w, height: h);
    var seed = 42;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        image.setPixelRgb(
          x,
          y,
          seed & 0xff,
          (seed >> 8) & 0xff,
          (seed >> 16) & 0xff,
        );
      }
    }
    return Uint8List.fromList(img.encodeJpg(image, quality: 95));
  }

  group('DoctorPhotoService', () {
    test('compresses a large photo under the Firestore cap', () {
      final source = noisyJpeg(1200, 900);
      final compressed = DoctorPhotoService.compressForFirestore(source);
      expect(
        compressed.length,
        lessThanOrEqualTo(DoctorPhotoService.maxPhotoBytes),
      );
      final encoded = DoctorPhotoService.encodeForFirestore(source);
      expect(
        encoded.length,
        lessThanOrEqualTo(DoctorPhotoService.maxBase64Length),
      );
      // Square avatar crop.
      final decoded = img.decodeImage(compressed)!;
      expect(decoded.width, decoded.height);
      expect(decoded.width, lessThanOrEqualTo(512));
    });

    test('rejects empty and non-image input', () {
      expect(
        () => DoctorPhotoService.compressForFirestore(Uint8List(0)),
        throwsFormatException,
      );
      expect(
        () => DoctorPhotoService.compressForFirestore(
          Uint8List.fromList(utf8.encode('not an image')),
        ),
        throwsFormatException,
      );
    });

    test('ownership: only the doctor themself can edit the photo', () {
      expect(
        DoctorPhotoService.canEditPhoto(currentUid: 'doc1', doctorId: 'doc1'),
        isTrue,
      );
      expect(
        DoctorPhotoService.canEditPhoto(currentUid: 'doc2', doctorId: 'doc1'),
        isFalse,
      );
      expect(
        DoctorPhotoService.canEditPhoto(currentUid: null, doctorId: 'doc1'),
        isFalse,
      );
      expect(
        DoctorPhotoService.canEditPhoto(currentUid: '', doctorId: ''),
        isFalse,
      );
    });

    test('tryDecode guards absent/oversized/corrupt values', () {
      expect(DoctorPhotoService.tryDecode(null), isNull);
      expect(DoctorPhotoService.tryDecode(''), isNull);
      expect(
        DoctorPhotoService.tryDecode(
          'A' * (DoctorPhotoService.maxBase64Length + 4),
        ),
        isNull,
      );
      expect(DoctorPhotoService.tryDecode('!!!not-base64!!!'), isNull);
      final ok = DoctorPhotoService.encodeForFirestore(noisyJpeg(64, 64));
      expect(DoctorPhotoService.tryDecode(ok), isNotNull);
    });
  });

  group('RegisteredDoctor photo field', () {
    test('fromMap keeps a within-cap photo, drops oversized/non-string', () {
      final ok = DoctorPhotoService.encodeForFirestore(noisyJpeg(64, 64));
      final withPhoto = RegisteredDoctor.fromMap('d1', {
        'name': 'Dr A',
        'verified': true,
        'photoBase64': ok,
      });
      expect(withPhoto.hasPhoto, isTrue);
      expect(withPhoto.photoBytes, isNotNull);

      final oversized = RegisteredDoctor.fromMap('d2', {
        'photoBase64': 'A' * (DoctorPhotoService.maxBase64Length + 4),
      });
      expect(oversized.photoBase64, isNull);
      expect(oversized.hasPhoto, isFalse);

      final wrongType = RegisteredDoctor.fromMap('d3', {'photoBase64': 123});
      expect(wrongType.photoBase64, isNull);
    });

    test('copyWith clearPhoto removes the photo only', () {
      final ok = DoctorPhotoService.encodeForFirestore(noisyJpeg(64, 64));
      const base = RegisteredDoctor(id: 'd1', name: 'Dr A', verified: true);
      final withPhoto = base.copyWith(photoBase64: ok);
      expect(withPhoto.hasPhoto, isTrue);
      final cleared = withPhoto.copyWith(clearPhoto: true);
      expect(cleared.hasPhoto, isFalse);
      expect(cleared.verified, isTrue);
      expect(cleared.name, 'Dr A');
    });
  });

  group('IllustrativeVetAvatar', () {
    test('palette is deterministic per seed and varies across doctors', () {
      expect(
        IllustrativeVetAvatar.paletteIndexFor('dir-01'),
        IllustrativeVetAvatar.paletteIndexFor('dir-01'),
      );
      final indices = {
        for (final d in doctorDirectory)
          IllustrativeVetAvatar.paletteIndexFor(d.id),
      };
      expect(indices.length, greaterThan(3));
    });

    testWidgets('renders as labelled illustrative artwork, no photo', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: IllustrativeVetAvatar(seed: 'dir-01', initials: 'FK'),
          ),
        ),
      );
      expect(find.byType(Image), findsNothing);
      expect(
        find.bySemanticsLabel('Illustrative avatar for FK'),
        findsOneWidget,
      );
    });
  });

  group('Directory (unclaimed) profile UI', () {
    final doctor = doctorDirectory.first;

    testWidgets('card shows illustrative + not-yet-on-VetAware labels', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DirectoryDoctorCard(doctor: doctor)),
        ),
      );
      await tester.pump();
      expect(find.text(doctor.name), findsOneWidget);
      expect(find.text('Illustrative avatar'), findsOneWidget);
      expect(find.text('Not yet on VetAware'), findsOneWidget);
      expect(find.byType(VerifiedBadge), findsNothing);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('detail preserves source attribution + honesty notes', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: DirectoryDoctorDetailScreen(doctor: doctor)),
      );
      await tester.pump();
      expect(find.text('Illustrative avatar'), findsOneWidget);
      expect(
        find.textContaining('Public directory — not yet on VetAware'),
        findsOneWidget,
      );
      expect(find.textContaining('not been claimed'), findsOneWidget);
      // Source attribution preserved verbatim.
      expect(
        find.textContaining(
          'Source (checked ${doctor.dateChecked}): ${doctor.sourceUrl}',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('not a photo of ${doctor.name}'),
        findsOneWidget,
      );
      expect(find.text('Request Appointment'), findsNothing);
      expect(find.byType(VerifiedBadge), findsNothing);
    });
  });

  group('Registered doctor profile UI', () {
    testWidgets('verified card shows verified badge; photo renders', (
      tester,
    ) async {
      final photo = DoctorPhotoService.encodeForFirestore(noisyJpeg(80, 80));
      final doctor = RegisteredDoctor(
        id: 'doc-verified',
        name: 'Dr Verified',
        specialization: 'Small animal surgery',
        clinic: 'City Vet',
        city: 'Lahore',
        fee: 'Rs 2,500',
        verified: true,
        photoBase64: photo,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 220,
              height: 316,
              child: DoctorCard(doctor: doctor),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Verified on VetAware'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Illustrative avatar'), findsNothing);
    });

    testWidgets('unverified, photoless detail: no verified badge, '
        'illustrative label, no booking, no photo editor for others', (
      tester,
    ) async {
      const doctor = RegisteredDoctor(
        id: 'doc-pending',
        name: 'Dr Pending',
        verified: false,
      );
      await tester.pumpWidget(
        const MaterialApp(home: DoctorDetailScreen(doctor: doctor)),
      );
      await tester.pump();
      expect(find.byType(VerifiedBadge), findsNothing);
      expect(find.text('Illustrative avatar'), findsOneWidget);
      expect(find.textContaining('pending verification'), findsWidgets);
      expect(find.text('Request Appointment'), findsNothing);
      expect(find.text('Upload photo'), findsNothing);
    });

    testWidgets('verified photoless detail still labels illustrative avatar', (
      tester,
    ) async {
      const doctor = RegisteredDoctor(
        id: 'doc-verified',
        name: 'Dr Verified',
        verified: true,
      );
      await tester.pumpWidget(
        const MaterialApp(home: DoctorDetailScreen(doctor: doctor)),
      );
      await tester.pump();
      expect(find.text('Verified on VetAware'), findsOneWidget);
      expect(find.text('Illustrative avatar'), findsOneWidget);
      expect(find.text('Request Appointment'), findsOneWidget);
    });
  });

  group('firestore.rules doctor photo guards (static)', () {
    final rules = File('firestore.rules')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

    test('photoBase64 is size-capped on doctors/{doctorId}', () {
      expect(rules, contains('d.photoBase64.size() <= 245760'));
      expect(
        DoctorPhotoService.maxBase64Length,
        245760,
        reason: 'client cap must mirror the rules cap',
      );
    });

    test('only self (or admin) writes the doctor doc; verified untouched', () {
      expect(rules, contains('allow create: if isSelf(doctorId)'));
      expect(rules, contains('|| (isSelf(doctorId)'));
      expect(
        rules,
        contains(
          "request.resource.data.get('verified', false)\n"
          '                 == resource.data.get(\'verified\', false)',
        ),
      );
    });

    test('legacy imageBase64 stays banned on the public doctor doc', () {
      final doctorsBlock = rules.substring(rules.indexOf('match /doctors/'));
      expect(doctorsBlock, contains("'imageBase64'"));
    });
  });
}
