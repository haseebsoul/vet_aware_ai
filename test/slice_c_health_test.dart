import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/health_screen.dart';
import 'package:vet_aware_ai/services/ai_provider.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

void main() {
  testWidgets('health hub shows AI care, reminders and timeline', (
    tester,
  ) async {
    final pet = Pet(
      id: 'p1',
      name: 'Milo',
      breed: 'Tabby',
      age: 3,
      createdAt: DateTime(2026, 1, 2),
      vaccinationRecords: [
        VaccinationRecord(
          name: 'Rabies',
          date: DateTime(2026, 1, 3),
          nextDue: DateTime.now().add(const Duration(days: 5)),
          clinic: 'Paws & Care Clinic',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: HealthScreen(
          initialPets: [pet],
          aiService: AiService(providers: const []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('AI CARE'), findsOneWidget);
    expect(
      find.textContaining('Guided triage (AI provider not configured)'),
      findsOneWidget,
    );
    expect(find.text('Health check'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Rabies due soon'),
      200,
    );
    expect(find.textContaining('Rabies due soon'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Records timeline'), 200);
    expect(find.textContaining('Milo · Rabies'), findsWidgets);
  });
}
