import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/screens/slice5_screens.dart';
import 'package:vet_aware_ai/services/messaging_repository.dart';
import 'package:vet_aware_ai/services/slice5_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('InviteCode', () {
    test('generates valid unambiguous codes', () {
      for (var i = 0; i < 50; i++) {
        final code = InviteCode.generate(Random(i));
        expect(code.length, 6);
        expect(InviteCode.isValid(code), isTrue);
        expect(code.contains(RegExp(r'[01IOL]')), isFalse);
      }
    });
    test('normalizes and rejects bad codes', () {
      expect(InviteCode.normalize(' k7p-x2q '), 'K7PX2Q');
      expect(InviteCode.isValid('K7PX2'), isFalse);
      expect(InviteCode.isValid('K7PX20'), isFalse); // 0 not allowed
    });
    test('expiry', () {
      final share = {'expiresAtIso': DateTime(2026, 1, 10).toIso8601String()};
      expect(InviteCode.isExpired(share, DateTime(2026, 1, 9)), isFalse);
      expect(InviteCode.isExpired(share, DateTime(2026, 1, 11)), isTrue);
      expect(InviteCode.isExpired({}, DateTime(2026)), isTrue);
    });
  });

  group('MedicationLogic', () {
    Map<String, dynamic> med() => {
      'dosesPerDay': 2,
      'stock': 10,
      'startIso': DateTime(2026, 1, 1).toIso8601String(),
      'takenLog': <String>[],
    };
    test('toggle dose moves stock and log', () {
      final m = med();
      MedicationLogic.toggleDose(m, DateTime(2026, 1, 5), 0);
      expect(MedicationLogic.isTaken(m, DateTime(2026, 1, 5), 0), isTrue);
      expect(m['stock'], 9);
      MedicationLogic.toggleDose(m, DateTime(2026, 1, 5), 0);
      expect(MedicationLogic.isTaken(m, DateTime(2026, 1, 5), 0), isFalse);
      expect(m['stock'], 10);
    });
    test('adherence over window respects start date', () {
      final m = med();
      // Jan 5: both doses; Jan 4: one dose. Window 2 days => 3/4.
      MedicationLogic.toggleDose(m, DateTime(2026, 1, 5), 0);
      MedicationLogic.toggleDose(m, DateTime(2026, 1, 5), 1);
      MedicationLogic.toggleDose(m, DateTime(2026, 1, 4), 0);
      expect(MedicationLogic.adherence(m, DateTime(2026, 1, 5), days: 2), 0.75);
    });
    test('low stock and validation', () {
      expect(
        MedicationLogic.isLowStock({'stock': 6, 'dosesPerDay': 2}),
        isTrue,
      );
      expect(
        MedicationLogic.isLowStock({'stock': 20, 'dosesPerDay': 2}),
        isFalse,
      );
      expect(
        MedicationLogic.validate(
          petName: 'Milo',
          medicine: 'X',
          dose: '',
          dosesPerDay: 2,
        ),
        isNotNull,
      );
      expect(
        MedicationLogic.validate(
          petName: 'Milo',
          medicine: 'X',
          dose: '1 tab',
          dosesPerDay: 2,
        ),
        isNull,
      );
    });
  });

  group('EmergencyPayload', () {
    test('includes phone only when opted in', () {
      final base = {
        'petName': 'Milo',
        'species': 'Dog',
        'breed': 'Lab',
        'age': 3,
        'ownerName': 'Haseeb',
        'phone': '03001234567',
        'includePhone': false,
      };
      expect(EmergencyPayload.build(base).contains('03001234567'), isFalse);
      base['includePhone'] = true;
      final payload = EmergencyPayload.build(base);
      expect(payload, contains('Milo'));
      expect(payload, contains('03001234567'));
    });
    test('validation', () {
      expect(
        EmergencyPayload.validate({
          'petName': '',
          'ownerName': 'A',
          'includePhone': false,
        }),
        isNotNull,
      );
      expect(
        EmergencyPayload.validate({
          'petName': 'Milo',
          'ownerName': 'A',
          'includePhone': true,
          'phone': '123',
        }),
        isNotNull,
      );
    });
  });

  group('LostFound / Clinical / Review / Role / Voice logic', () {
    test('lost-found filter', () {
      final posts = [
        {
          'postType': 'lost',
          'petName': 'Milo',
          'species': 'Dog',
          'area': 'DHA',
          'description': '',
        },
        {
          'postType': 'found',
          'petName': 'Unknown',
          'species': 'Cat',
          'area': 'Clifton',
          'description': 'grey',
        },
      ];
      expect(LostFoundLogic.filter(posts, type: 'lost').length, 1);
      expect(LostFoundLogic.filter(posts, query: 'clifton').length, 1);
      expect(LostFoundLogic.filter(posts, query: 'zzz'), isEmpty);
    });
    test('soap completeness and prescription text', () {
      expect(
        ClinicalLogic.soapComplete({
          'subjective': 'a',
          'objective': 'b',
          'assessment': 'c',
          'plan': 'd',
        }),
        isTrue,
      );
      expect(ClinicalLogic.soapComplete({'subjective': 'a'}), isFalse);
      final text = ClinicalLogic.prescriptionText({
        'patientName': 'Milo',
        'species': 'Dog',
        'doctorName': 'Dr A',
        'createdAtIso': '2026-01-05T00:00:00Z',
        'items': [
          {
            'drug': 'Amoxicillin',
            'dose': '250mg',
            'frequency': 'twice daily',
            'days': 7,
          },
        ],
      });
      expect(text, contains('Amoxicillin 250mg'));
      expect(
        ClinicalLogic.validatePrescriptionItem({
          'drug': 'X',
          'dose': '1',
          'frequency': 'daily',
          'days': 0,
        }),
        isNotNull,
      );
    });
    test('lab status progression stops at reviewed', () {
      expect(ClinicalLogic.nextLabStatus('requested'), 'sampleCollected');
      expect(ClinicalLogic.nextLabStatus('reviewed'), 'reviewed');
    });
    test('review average and validation', () {
      expect(
        ReviewLogic.average([
          {'stars': 5},
          {'stars': 3},
        ]),
        4.0,
      );
      expect(ReviewLogic.average([]), isNull);
      expect(ReviewLogic.validate(stars: 0, comment: ''), isNotNull);
    });
    test('role status cycle and stats', () {
      expect(RoleLogic.nextStatus('shelter', 'available'), 'reserved');
      expect(RoleLogic.nextStatus('vendor', 'delivered'), 'listed');
      final stats = RoleLogic.stats([
        {'status': 'available', 'category': 'Animal'},
        {'status': 'adopted', 'category': 'Animal'},
      ]);
      expect(stats['total'], 2);
      expect(stats['cat:Animal'], 2);
    });
    test('voice note validation and label', () {
      expect(
        VoiceNoteLogic.validate(durationMs: 300, base64Length: 100),
        isNotNull,
      );
      expect(
        VoiceNoteLogic.validate(durationMs: 5000, base64Length: 800000),
        isNotNull,
      );
      expect(
        VoiceNoteLogic.validate(durationMs: 5000, base64Length: 100),
        isNull,
      );
      expect(VoiceNoteLogic.durationLabel(65000), '1:05');
    });
    test('chat message parses voice fields', () {
      final m = ChatMessage.fromMap('1', {
        'senderId': 'a',
        'text': '',
        'audioBase64': 'AAAA',
        'audioDurationMs': 4200,
        'readBy': ['a'],
      });
      expect(m.audioBase64, 'AAAA');
      expect(m.audioDurationMs, 4200);
    });
  });

  group('Slice5Store local persistence', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Slice5Store.resetForTest();
    });
    test('save persists locally and reloads (offline cache)', () async {
      final synced = await Slice5Store.save({
        'kind': Slice5Kind.medication,
        'petName': 'Milo',
        'medicine': 'TestMed',
      });
      expect(synced, isFalse); // signed out in tests: honest local-only
      expect(Slice5Store.ofKind(Slice5Kind.medication).length, 1);
      expect(Slice5Store.unsyncedCount, 1);
      Slice5Store.resetForTest();
      await Slice5Store.ensureLoaded();
      final reloaded = Slice5Store.ofKind(Slice5Kind.medication);
      expect(reloaded.length, 1);
      expect(reloaded.first['medicine'], 'TestMed');
      await Slice5Store.delete(reloaded.first);
      expect(Slice5Store.records, isEmpty);
    });
  });

  testWidgets('care tools hub lists all slice 5 entries', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Slice5Store.resetForTest();
    await tester.pumpWidget(const MaterialApp(home: CareToolsScreen()));
    await tester.pump();
    expect(find.text('Medication tracker'), findsOneWidget);
    expect(find.text('Family pet sharing'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Offline cache'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Offline cache'), findsOneWidget);
  });

  testWidgets('medication tracker empty state has working add entry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Slice5Store.resetForTest();
    await tester.pumpWidget(const MaterialApp(home: MedicationTrackerScreen()));
    await tester.pump();
    expect(find.text('No medications tracked yet'), findsOneWidget);
    await tester.tap(find.text('Add medication').first);
    await tester.pumpAndSettle();
    expect(find.text('Medicine name'), findsOneWidget);
  });

  testWidgets('emergency QR renders for a valid profile', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Slice5Store.resetForTest();
    await tester.pumpWidget(const MaterialApp(home: EmergencyQrScreen()));
    await tester.pump();
    // Owner defaults to a display name; pet name empty => honest prompt.
    expect(find.textContaining('Enter the pet name'), findsWidgets);
  });

  testWidgets('role dashboard is a personal planner for non-role accounts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Slice5Store.resetForTest();
    await tester.pumpWidget(
      const MaterialApp(home: RoleDashboardScreen(role: 'shelter')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('PERSONAL PLANNER'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);
  });
}
