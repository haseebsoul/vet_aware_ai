class TriageResult {
  final String urgency;
  final String explanation;
  const TriageResult(this.urgency, this.explanation);
}

class HealthTriageService {
  static const emergencySymptoms = <String>{
    'Difficulty breathing', 'Collapse or unresponsiveness', 'Ongoing seizure',
    'Severe or uncontrolled bleeding', 'Possible poisoning or toxin ingestion',
    'Severe trauma', 'Straining to urinate with no urine',
  };

  static TriageResult assess({required Iterable<String> symptoms, required int durationDays, required int severity}) {
    final selected = symptoms.toSet();
    if (selected.any(emergencySymptoms.contains)) {
      return const TriageResult('emergency', 'A selected warning sign can need immediate care. Contact an emergency veterinarian now; do not wait for online guidance.');
    }
    if (severity >= 4 || durationDays >= 3) {
      return const TriageResult('contact_vet_soon', 'More severe or persistent symptoms deserve prompt professional advice. Online guidance cannot replace an examination.');
    }
    return const TriageResult('monitor', 'Record changes and contact a veterinarian if symptoms persist, worsen, or concern you. This is not a diagnosis.');
  }
}
