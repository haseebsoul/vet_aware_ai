import '../models/pet.dart';

enum Urgency { monitor, seeVetSoon, urgent, emergency }

extension UrgencyLabel on Urgency {
  String get label => switch (this) {
    Urgency.monitor => 'Monitor at home',
    Urgency.seeVetSoon => 'See a vet soon',
    Urgency.urgent => 'Urgent — contact a vet today',
    Urgency.emergency => 'Emergency — seek veterinary care now',
  };
}

class HealthCheckResult {
  final Urgency urgency;
  final String headline;
  final List<String> guidance;
  final List<String> redFlagsFound;
  const HealthCheckResult({
    required this.urgency,
    required this.headline,
    required this.guidance,
    required this.redFlagsFound,
  });
  bool get isEmergency => urgency == Urgency.emergency;
}

/// Rule-based *guidance only*. This is not a diagnosis, never recommends
/// medication/dosages, and escalates emergency red flags immediately.
class HealthCheckService {
  HealthCheckService._();

  static const String disclaimer =
      'VetAware AI does not diagnose illness and does not replace a '
      'veterinarian. This guidance is general information only. If you are '
      'worried about your pet, contact a veterinarian.';

  static const List<String> symptoms = [
    'Not eating',
    'Vomiting',
    'Diarrhoea',
    'Lethargy / low energy',
    'Coughing or sneezing',
    'Limping',
    'Scratching / skin irritation',
    'Excessive thirst',
    'Hiding or behaviour change',
    'Weight change',
  ];

  static const List<String> redFlags = [
    'Difficulty breathing',
    'Collapse or unresponsiveness',
    'Seizure',
    'Heavy bleeding',
    'Suspected poisoning',
    'Unable to urinate',
    'Severe pain or crying out',
    'Repeated vomiting with weakness',
  ];

  static const List<String> durations = [
    'Just started (under 24 hours)',
    '1–2 days',
    '3–7 days',
    'More than a week',
  ];
  static const List<String> severities = ['Mild', 'Moderate', 'Severe'];

  static HealthCheckResult evaluate({
    required Pet pet,
    required Set<String> selectedSymptoms,
    required Set<String> selectedRedFlags,
    required String duration,
    required String severity,
  }) {
    if (selectedRedFlags.isNotEmpty) {
      return HealthCheckResult(
        urgency: Urgency.emergency,
        headline: '${pet.name} needs emergency veterinary care now.',
        redFlagsFound: selectedRedFlags.toList(),
        guidance: const [
          'Contact an emergency veterinary clinic immediately or go there now.',
          'Keep your pet warm, calm and still while travelling.',
          'Do not give human medication or induce vomiting unless a vet tells you to.',
          'If poisoning is suspected, bring the packaging/substance details with you.',
        ],
      );
    }
    var score = 0;
    score += selectedSymptoms.length;
    if (severity == 'Moderate') score += 2;
    if (severity == 'Severe') score += 4;
    if (duration == '3–7 days') score += 1;
    if (duration == 'More than a week') score += 2;
    if (selectedSymptoms.contains('Not eating') &&
        duration != 'Just started (under 24 hours)') {
      score += 2;
    }
    if (pet.age >= 10) score += 1; // senior pets warrant earlier review

    if (score >= 6) {
      return HealthCheckResult(
        urgency: Urgency.urgent,
        headline: 'Contact a veterinarian today about ${pet.name}.',
        redFlagsFound: const [],
        guidance: const [
          'Call your vet today and describe the symptoms, duration and severity.',
          'Keep fresh water available and note appetite, energy and toilet habits.',
          'Do not start any medication unless prescribed by a veterinarian.',
          'Seek emergency care if breathing difficulty, collapse, seizure or heavy bleeding occurs.',
        ],
      );
    }
    if (score >= 3) {
      return HealthCheckResult(
        urgency: Urgency.seeVetSoon,
        headline: 'Book a veterinary appointment soon for ${pet.name}.',
        redFlagsFound: const [],
        guidance: const [
          'Arrange a vet visit within the next 24–48 hours, sooner if symptoms worsen.',
          'Monitor appetite, water intake, energy and toilet habits and note changes.',
          'Keep your pet rested and avoid new foods or treats for now.',
          'Do not give human medication — many are toxic to pets.',
        ],
      );
    }
    return HealthCheckResult(
      urgency: Urgency.monitor,
      headline: 'Monitor ${pet.name} closely at home for now.',
      redFlagsFound: const [],
      guidance: const [
        'Watch appetite, energy, breathing and toilet habits over the next 24 hours.',
        'Keep fresh water available and let your pet rest somewhere quiet.',
        'Contact a vet if symptoms persist beyond 24–48 hours or get worse.',
        'Seek emergency care immediately for breathing difficulty, collapse, seizure, heavy bleeding or suspected poisoning.',
      ],
    );
  }
}
