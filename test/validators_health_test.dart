import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/services/health_check_service.dart';
import 'package:vet_aware_ai/services/pet_repository.dart';
import 'package:vet_aware_ai/utils/validators.dart';

void main() {
  group('validators', () {
    test('email/password/confirm', () {
      expect(Validators.email(''), 'Enter your email.');
      expect(Validators.email('nope'), 'Enter a valid email address.');
      expect(Validators.email('a@b.co'), isNull);
      expect(
        Validators.password('short'),
        'Password must be at least 8 characters.',
      );
      expect(Validators.confirmPassword('x', 'y'), 'Passwords do not match.');
    });
    test('pet limits mirror firestore rules', () {
      expect(Validators.age('30'), isNull);
      expect(Validators.age('31'), 'Age must be between 0 and 30.');
      expect(Validators.weightKg(''), isNull);
      expect(Validators.weightKg('0'), isNotNull);
      expect(Validators.petName('x' * 81), isNotNull);
    });
    test('greeting is time-aware', () {
      expect(Validators.greetingForHour(8), 'Good morning');
      expect(Validators.greetingForHour(14), 'Good afternoon');
      expect(Validators.greetingForHour(20), 'Good evening');
    });
  });

  group('health check rules', () {
    const pet = Pet(id: '1', name: 'Milo', breed: 'Beagle', age: 4);
    test('red flag escalates to emergency', () {
      final r = HealthCheckService.evaluate(
        pet: pet,
        selectedSymptoms: const {},
        selectedRedFlags: const {'Difficulty breathing'},
        duration: 'Just started (under 24 hours)',
        severity: 'Mild',
      );
      expect(r.urgency, Urgency.emergency);
      expect(r.guidance.join(' '), isNot(contains('mg')));
    });
    test('mild short symptom monitors; severe persistent is urgent', () {
      final mild = HealthCheckService.evaluate(
        pet: pet,
        selectedSymptoms: const {'Scratching / skin irritation'},
        selectedRedFlags: const {},
        duration: 'Just started (under 24 hours)',
        severity: 'Mild',
      );
      expect(mild.urgency, Urgency.monitor);
      final severe = HealthCheckService.evaluate(
        pet: pet,
        selectedSymptoms: const {
          'Not eating',
          'Vomiting',
          'Lethargy / low energy',
        },
        selectedRedFlags: const {},
        duration: 'More than a week',
        severity: 'Severe',
      );
      expect(severe.urgency, Urgency.urgent);
    });
  });

  group('search', () {
    const pets = [
      Pet(id: '1', name: 'Milo', breed: 'Beagle', age: 2),
      Pet(
        id: '2',
        name: 'Milo',
        species: 'Cat',
        breed: 'Persian',
        age: 3,
        isFavourite: true,
      ),
      Pet(id: '3', name: 'Coco', species: 'Bird', breed: 'Parrot', age: 1),
    ];
    test('matches name/breed/species, favourites first', () {
      expect(PetRepository.filterAndSort(pets, 'milo').first.id, '2');
      expect(PetRepository.filterAndSort(pets, 'parrot').single.name, 'Coco');
      expect(PetRepository.filterAndSort(pets, 'cat').single.id, '2');
      expect(PetRepository.filterAndSort(pets, 'zzz'), isEmpty);
    });
  });
}
