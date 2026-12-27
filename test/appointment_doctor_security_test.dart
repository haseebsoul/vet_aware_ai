import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_aware_ai/data/registered_doctor.dart';
import 'package:vet_aware_ai/screens/doctors_screen.dart';
import 'package:vet_aware_ai/services/doctor_repository.dart';

/// Slice A: appointment/doctor security.
///
/// Covers the client-side bookability filter + booking UI gate, and
/// statically guards the Firestore rules clauses (no rules emulator in
/// this repo, so the rules assertions check the exact predicates the
/// create/update rules must keep — they are not a substitute for
/// emulator tests before deploy).
void main() {
  const verified = RegisteredDoctor(
    id: 'doc-verified',
    name: 'Dr Verified',
    verified: true,
  );
  const unverified = RegisteredDoctor(
    id: 'doc-pending',
    name: 'Dr Pending',
    verified: false,
  );
  const self = RegisteredDoctor(id: 'me', name: 'Dr Self', verified: true);

  group('DoctorRepository.bookableDoctors', () {
    test('filters unverified doctors out of the bookable list', () {
      final result = DoctorRepository.bookableDoctors([unverified, verified]);
      expect(result.map((d) => d.id), ['doc-verified']);
    });

    test('excludes the signed-in user (no self-booking)', () {
      final result = DoctorRepository.bookableDoctors([
        self,
        verified,
      ], currentUid: 'me');
      expect(result.map((d) => d.id), ['doc-verified']);
    });

    test('empty when every doctor is unverified', () {
      expect(DoctorRepository.bookableDoctors([unverified]), isEmpty);
    });

    test('verified flag is only true for a real boolean true', () {
      expect(
        RegisteredDoctor.fromMap('a', {'verified': true}).verified,
        isTrue,
      );
      expect(
        RegisteredDoctor.fromMap('a', {'verified': 'true'}).verified,
        isFalse,
      );
      expect(RegisteredDoctor.fromMap('a', const {}).verified, isFalse);
    });
  });

  group('DoctorDetailScreen booking gate', () {
    testWidgets('verified doctor can be booked', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: DoctorDetailScreen(doctor: verified)),
      );
      await tester.pump();
      expect(find.text('Request Appointment'), findsOneWidget);
      expect(find.textContaining('pending verification'), findsNothing);
    });

    testWidgets('unverified doctor has no booking action', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: DoctorDetailScreen(doctor: unverified)),
      );
      await tester.pump();
      expect(find.text('Request Appointment'), findsNothing);
      expect(find.textContaining('pending verification'), findsOneWidget);
    });
  });

  group('firestore.rules appointment guards (static)', () {
    final rules = File('firestore.rules').readAsStringSync();
    final start = rules.indexOf('match /appointments/{appointmentId}');
    final end = rules.indexOf('match /doctors/{doctorId}');
    final block = rules.substring(start, end);

    test('create requires an existing verified doctor with doctor role', () {
      expect(
        block,
        contains('isBookableDoctor(request.resource.data.doctorId)'),
      );
      expect(block, contains('documents/doctors/\$(doctorId)'));
      expect(block, contains(".data.get('verified', false) == true"));
      expect(block, contains('documents/users/\$(doctorId)'));
      expect(block, contains(".data.get('role', '') == 'doctor'"));
    });

    test('create requires owner == caller and forbids self-booking', () {
      expect(block, contains('request.resource.data.ownerUid == uid()'));
      expect(block, contains('doctorId != uid()'));
    });

    test('update cannot change doctorId/ownerUid/protected fields', () {
      expect(block, contains('allow update: if protectedUnchanged()'));
      for (final field in [
        'doctorId',
        'ownerUid',
        'dateIso',
        'slot',
        'petId',
        'petName',
        'reason',
        'createdAt',
      ]) {
        expect(block, contains("after.get('$field'"), reason: field);
      }
      // Non-admin updates stay status-only on top of that.
      expect(block, contains(".hasOnly(['status', 'updatedAt'])"));
    });
  });
}
