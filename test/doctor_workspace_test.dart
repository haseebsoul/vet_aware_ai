import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/services/doctor_workspace_service.dart';
import 'package:vet_aware_ai/services/slice5_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await (await SharedPreferences.getInstance()).clear();
    Slice5Store.resetForTest();
  });

  group('DoctorAvailability', () {
    test('defaults are Mon-Sat 10-18 hourly with a summary', () {
      final a = DoctorAvailability.defaults();
      expect(a.validate(), isNull);
      expect(a.summary, 'Mon–Sat · 10:00 AM – 6:00 PM · 60-min slots');
      // 2026-12-21 is a Monday.
      final monday = DateTime(2026, 12, 21);
      expect(a.slotsForDate(monday).first, '10:00 AM');
      expect(a.slotsForDate(monday).last, '5:00 PM');
      expect(a.slotsForDate(monday).length, 8);
      // Sunday closed.
      expect(a.slotsForDate(DateTime(2026, 12, 27)), isEmpty);
    });

    test('blocked dates, booked slots and not-accepting yield no slots', () {
      final monday = DateTime(2026, 12, 21);
      final blocked = DoctorAvailability.defaults().copyWith(
        blockedDates: ['2026-12-21'],
      );
      expect(blocked.slotsForDate(monday), isEmpty);
      final a = DoctorAvailability.defaults();
      expect(
        a.slotsForDate(monday, booked: {'10:00 AM'}),
        isNot(contains('10:00 AM')),
      );
      expect(
        a.copyWith(acceptingBookings: false).slotsForDate(monday),
        isEmpty,
      );
      expect(
        a.copyWith(acceptingBookings: false).summary,
        'Not accepting bookings',
      );
    });

    test('30-minute slots and validation errors', () {
      final a = DoctorAvailability.defaults().copyWith(slotMinutes: 30);
      expect(a.slotsForDate(DateTime(2026, 12, 21)).length, 16);
      expect(a.slotsForDate(DateTime(2026, 12, 21))[1], '10:30 AM');
      final bad = DoctorAvailability(
        acceptingBookings: true,
        slotMinutes: 60,
        days: {
          for (var d = 1; d <= 7; d++)
            d: (enabled: d == 1, start: '18:00', end: '10:00'),
        },
        blockedDates: const [],
      );
      expect(bad.validate(), contains('closing time'));
      final none = DoctorAvailability(
        acceptingBookings: true,
        slotMinutes: 60,
        days: {
          for (var d = 1; d <= 7; d++)
            d: (enabled: false, start: '10:00', end: '18:00'),
        },
        blockedDates: const [],
      );
      expect(none.validate(), contains('at least one working day'));
    });

    test('map round-trip preserves days, slots and blocked dates', () {
      final a = DoctorAvailability.defaults().copyWith(
        slotMinutes: 45,
        blockedDates: ['2026-12-25'],
      );
      final back = DoctorAvailability.fromMap(a.toMap());
      expect(back.slotMinutes, 45);
      expect(back.blockedDates, ['2026-12-25']);
      expect(back.days[7]!.enabled, isFalse);
      expect(back.summary, a.summary);
      expect(DoctorAvailability.fromMap(null).summary, contains('Mon–Sat'));
      expect(DoctorAvailability.fromMap('junk').slotMinutes, 60);
    });
  });

  group('ConsultationLogic', () {
    final appt = <String, dynamic>{
      'id': 'appt-1',
      'ownerUid': 'owner-1',
      'doctorId': 'doc-1',
      'dateIso': '2026-12-21',
      'slot': '10:00 AM',
      'petName': 'Milo',
      'petSpecies': 'Dog',
      'reason': 'Vaccination',
      'status': 'confirmed',
    };

    test('builds a linked record from an appointment', () {
      final c = ConsultationLogic.fromAppointment(
        appt,
        doctorId: 'doc-1',
        mode: 'telehealth',
        startNow: true,
      );
      expect(c['appointmentId'], 'appt-1');
      expect(c['ownerUid'], 'owner-1');
      expect(c['status'], 'inProgress');
      expect(c['startedAtIso'], isNotNull);
      expect(c['sample'], isFalse);
    });

    test('sample appointments produce sample consultations', () {
      final c = ConsultationLogic.fromAppointment(
        {...appt, 'isSample': true},
        doctorId: 'd1',
        mode: 'inPerson',
      );
      expect(c['sample'], isTrue);
      expect(c['status'], 'scheduled');
    });

    test('transitions are enforced', () {
      expect(
        ConsultationLogic.canTransition('scheduled', 'inProgress'),
        isTrue,
      );
      expect(
        ConsultationLogic.canTransition('scheduled', 'completed'),
        isFalse,
      );
      expect(
        ConsultationLogic.canTransition('completed', 'inProgress'),
        isFalse,
      );
      final fields = ConsultationLogic.transitionFields(
        {'status': 'inProgress'},
        'completed',
        outcome: ' vaccinated ',
      );
      expect(fields['status'], 'completed');
      expect(fields['completedAtIso'], isNotNull);
      expect(fields['outcome'], 'vaccinated');
      expect(
        () => ConsultationLogic.transitionFields({
          'status': 'completed',
        }, 'cancelled'),
        throwsStateError,
      );
    });

    test('validation', () {
      expect(
        ConsultationLogic.validate(
          petName: '',
          mode: 'phone',
          dateIso: '2026-12-21',
        ),
        isNotNull,
      );
      expect(
        ConsultationLogic.validate(
          petName: 'Milo',
          mode: 'carrierPigeon',
          dateIso: '2026-12-21',
        ),
        isNotNull,
      );
      expect(
        ConsultationLogic.validate(
          petName: 'Milo',
          mode: 'phone',
          dateIso: '2026-12-21',
        ),
        isNull,
      );
    });
  });

  group('FollowUpLogic', () {
    test('buckets by due date and open status', () {
      final today = DateTime(2026, 12, 21);
      DoctorRecord f(String due, String status) => {
        'dueDateIso': due,
        'status': status,
      };
      expect(
        FollowUpLogic.bucket(f('2026-12-20', 'pending'), today),
        'overdue',
      );
      expect(
        FollowUpLogic.bucket(f('2026-12-21', 'scheduled'), today),
        'today',
      );
      expect(
        FollowUpLogic.bucket(f('2026-12-28', 'pending'), today),
        'upcoming',
      );
      expect(FollowUpLogic.bucket(f('2026-12-20', 'completed'), today), 'done');
      expect(FollowUpLogic.bucket(f('2026-12-20', 'cancelled'), today), 'done');
    });

    test('build + validate', () {
      final f = FollowUpLogic.build(
        doctorId: 'doc-1',
        petName: ' Luna ',
        reason: 'Skin recheck',
        dueDateIso: '2026-12-28',
      );
      expect(f['petName'], 'Luna');
      expect(f['status'], 'pending');
      expect(f['sample'], isFalse);
      expect(
        FollowUpLogic.validate(
          petName: 'Luna',
          reason: '',
          dueDateIso: '2026-12-28',
        ),
        isNotNull,
      );
    });
  });

  group('sample data guard', () {
    test(
      'sample clinical records never sync and stay out of real view',
      () async {
        final synced = await Slice5Store.save({
          'kind': Slice5Kind.soapNote,
          'patientName': 'Milo',
          'sample': true,
        });
        expect(synced, isFalse);
        final record = Slice5Store.ofKind(Slice5Kind.soapNote).single;
        expect(record['ownerUid'], 'sample-demo');
        expect(record['synced'], isFalse);
        // Visible only in sample/demo mode, never in the real view.
        expect(
          Slice5Store.visibleOfKind(Slice5Kind.soapNote, sampleMode: true),
          hasLength(1),
        );
        expect(
          Slice5Store.visibleOfKind(Slice5Kind.soapNote, sampleMode: false),
          isEmpty,
        );
        // Not counted as waiting to sync.
        expect(Slice5Store.unsyncedCount, 0);
      },
    );

    test('real records are hidden from sample/demo view', () async {
      await Slice5Store.save({
        'kind': Slice5Kind.prescription,
        'patientName': 'RealPatient',
        'sample': false,
      });
      expect(
        Slice5Store.visibleOfKind(Slice5Kind.prescription, sampleMode: true),
        isEmpty,
      );
      // Signed out in tests: strict owner match keeps it out of a real
      // doctor view until it belongs to that doctor's uid.
      expect(
        Slice5Store.visibleOfKind(Slice5Kind.prescription, sampleMode: false),
        isEmpty,
      );
    });

    test('Firestore service refuses sample consultations/follow-ups', () async {
      expect(
        () => DoctorWorkspaceService.createConsultation({'sample': true}),
        throwsArgumentError,
      );
      expect(
        () => DoctorWorkspaceService.createFollowUp({'sample': true}),
        throwsArgumentError,
      );
    });

    test('on-device workspace starts empty and persists adds', () async {
      // Nothing is generated: no seeded follow-ups.
      expect(await SampleDoctorWorkspace.followUps(), isEmpty);
      await SampleDoctorWorkspace.addFollowUp(
        FollowUpLogic.build(
          doctorId: 'doc-1',
          petName: 'Milo',
          petSpecies: 'Dog',
          reason: 'Vaccination booster due',
          dueDateIso: '2026-12-28',
          sample: true,
        ),
      );
      final items = await SampleDoctorWorkspace.followUps();
      expect(items, hasLength(1));
      await SampleDoctorWorkspace.deleteFollowUp('${items.single['id']}');
      expect(await SampleDoctorWorkspace.followUps(), isEmpty);
    });

    test('sample consultations derive from confirmed sample cases', () async {
      final consults = await SampleDoctorWorkspace.consultations([
        {
          'id': 'sample-case-2',
          'doctorId': 'd1',
          'isSample': true,
          'status': 'confirmed',
          'dateIso': '2026-12-21',
          'slot': '12:00 PM',
          'petName': 'Luna',
          'petSpecies': 'Cat',
        },
        {
          'id': 'sample-case-1',
          'doctorId': 'd1',
          'isSample': true,
          'status': 'requested',
          'dateIso': '2026-12-21',
          'slot': '10:00 AM',
          'petName': 'Milo',
          'petSpecies': 'Dog',
        },
      ]);
      expect(consults, hasLength(1));
      expect(consults.single['sample'], isTrue);
      await SampleDoctorWorkspace.setConsultationStatus(
        '${consults.single['id']}',
        'inProgress',
      );
      final again = await SampleDoctorWorkspace.consultations([
        {
          'id': 'sample-case-2',
          'doctorId': 'd1',
          'isSample': true,
          'status': 'confirmed',
          'dateIso': '2026-12-21',
          'slot': '12:00 PM',
          'petName': 'Luna',
          'petSpecies': 'Cat',
        },
      ]);
      expect(again.single['status'], 'inProgress');
    });
  });

  testWidgets('non-doctor dashboard is honestly locked', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorDashboardScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Doctor account required'), findsOneWidget);
    expect(find.textContaining('SAMPLE'), findsNothing);
    expect(find.text('Visits'), findsNothing);
  });
}
