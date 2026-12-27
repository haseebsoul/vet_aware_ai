// Slice C phase-5 regression tests: quiet-hours minutes and
// date-only vaccination due wording.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/health_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/services/notification_service.dart';
import 'package:vet_aware_ai/services/sound_service.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('quiet hours keep picked minutes', () {
    const quiet = QuietHours(
      enabled: true,
      startHour: 22,
      startMinute: 30,
      endHour: 7,
      endMinute: 15,
    );
    test('contains is minute-aware overnight', () {
      expect(quiet.contains(DateTime(2026, 1, 1, 22, 29)), isFalse);
      expect(quiet.contains(DateTime(2026, 1, 1, 22, 30)), isTrue);
      expect(quiet.contains(DateTime(2026, 1, 2, 7, 14)), isTrue);
      expect(quiet.contains(DateTime(2026, 1, 2, 7, 15)), isFalse);
      expect(quiet.label, '22:30–07:15');
    });
    test('sound mirror parses new and legacy persisted values', () {
      final parsed = SoundQuietHours.parse('1:22:7:30:15');
      expect(parsed.contains(DateTime(2026, 1, 1, 22, 29)), isFalse);
      expect(parsed.contains(DateTime(2026, 1, 1, 22, 30)), isTrue);
      final legacy = SoundQuietHours.parse('1:22:7');
      expect(legacy.contains(DateTime(2026, 1, 1, 22, 0)), isTrue);
      expect(legacy.contains(DateTime(2026, 1, 2, 7, 0)), isFalse);
    });
  });

  testWidgets('vaccine due today/tomorrow is not overdue or "in 0 days"', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.initialize();
    await LocalStore.ensureLoaded();
    final now = DateTime.now();
    Pet pet(String id, String name, DateTime due) => Pet(
      id: id,
      name: name,
      species: 'Dog',
      breed: 'Pug',
      age: 2,
      gender: 'Female',
      vaccinationStatus: VaccinationStatus.vaccinated,
      vaccinationRecords: [VaccinationRecord(name: 'Rabies', nextDue: due)],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HealthScreen(
            initialPets: [
              pet('1', 'Bella', DateTime(now.year, now.month, now.day)),
              pet('2', 'Max', DateTime(now.year, now.month, now.day + 1)),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    // Reminders sit below the fold; scroll them into view.
    await tester.scrollUntilVisible(
      find.textContaining('Due today'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Due today'), findsOneWidget);
    expect(find.textContaining('Due tomorrow'), findsOneWidget);
    expect(find.textContaining('in 0 days'), findsNothing);
    expect(find.textContaining('overdue'), findsNothing);
  });
}
