import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/services/health_triage_service.dart';

void main() {
  group('Health triage safety', () {
    for (final symptom in HealthTriageService.emergencySymptoms) {
      test('$symptom always produces emergency guidance', () {
        final result = HealthTriageService.assess(symptoms: [symptom], durationDays: 0, severity: 1);
        expect(result.urgency, 'emergency');
        expect(result.explanation, contains('Contact an emergency veterinarian now'));
      });
    }

    test('persistent or severe non-red-flag symptoms prompt a veterinarian', () {
      expect(HealthTriageService.assess(symptoms: ['Vomiting'], durationDays: 1, severity: 4).urgency, 'contact_vet_soon');
      expect(HealthTriageService.assess(symptoms: ['Itching'], durationDays: 3, severity: 2).urgency, 'contact_vet_soon');
    });

    test('mild symptoms receive monitoring guidance without diagnosis or treatment', () {
      final result = HealthTriageService.assess(symptoms: ['Itching'], durationDays: 1, severity: 2);
      expect(result.urgency, 'monitor');
      expect(result.explanation, contains('not a diagnosis'));
      expect(result.explanation.toLowerCase(), isNot(contains('medication')));
    });
  });
}
