import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';

import '../models/health_assessment.dart';
import '../models/pet.dart';
import '../services/health_assessment_repository.dart';
import '../services/health_triage_service.dart';
import '../services/pet_repository.dart';
import 'find_vet_screen.dart';

class HealthCheckScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const HealthCheckScreen({super.key, this.onBack});

  @override
  State<HealthCheckScreen> createState() => _HealthCheckScreenState();
}

class _HealthCheckScreenState extends State<HealthCheckScreen> {
  static const symptoms = [
    ...HealthTriageService.emergencySymptoms,
    'Vomiting',
    'Diarrhea',
    'Reduced appetite',
    'Low energy',
    'Coughing or sneezing',
    'Itching or skin change',
    'Limping or discomfort',
    'Other concern',
  ];

  final _notes = TextEditingController();
  final Set<String> _selected = {};
  List<Pet> _availablePets = const [];
  String? _selectedPetId;
  int _days = 1;
  int _severity = 2;
  bool _saving = false;
  TriageResult? _result;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(
        appBar: AppBar(
          leading: widget.onBack == null
              ? null
              : IconButton(
                  tooltip: 'Back to Home',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onBack,
                ),
          title: const Text('Guided Health Check'),
        ),
        body: StreamBuilder<List<Pet>>(
          stream: PetRepository.instance.watchPets(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Your pets could not be loaded. Retry from My Pets.'),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            // Firestore creates fresh Pet instances on each emission. Keep the
            // selection by document ID so rebuilds and duplicate names are safe.
            _availablePets = snapshot.data!
                .where((pet) => pet.id != null && pet.id!.isNotEmpty)
                .toList();
            if (_selectedPetId == null ||
                !_availablePets.any((pet) => pet.id == _selectedPetId)) {
              _selectedPetId =
                  _availablePets.isEmpty ? null : _availablePets.first.id;
              _result = null;
            }

            if (_availablePets.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Add a pet profile before starting a health check.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final selectedPet = _availablePets.firstWhere(
              (pet) => pet.id == _selectedPetId,
            );

            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'This guided check collects observations and offers '
                      'conservative urgency guidance. It does not diagnose '
                      'conditions or prescribe treatment. If you believe your '
                      'pet is in immediate danger, contact an emergency '
                      'veterinarian now.',
                    ),
                  ),
                ),
                DropdownButtonFormField<String>(
                  key: const ValueKey('health-check-pet-dropdown'),
                  initialValue: _selectedPetId,
                  decoration: const InputDecoration(labelText: 'Pet'),
                  items: _availablePets
                      .map((pet) => DropdownMenuItem<String>(
                            value: pet.id!,
                            child: Text(pet.name),
                          ))
                      .toList(),
                  onChanged: (petId) => setState(() {
                    _selectedPetId = petId;
                    _result = null;
                  }),
                ),
                const SizedBox(height: 12),
                const Text(
                  'What have you noticed?',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final symptom in symptoms)
                      FilterChip(
                        label: Text(symptom),
                        selected: _selected.contains(symptom),
                        onSelected: (selected) => setState(() {
                          selected
                              ? _selected.add(symptom)
                              : _selected.remove(symptom);
                          _result = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _days,
                  decoration: const InputDecoration(labelText: 'Duration (days)'),
                  items: [
                    for (int i = 0; i <= 30; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          i == 0 ? 'Started today' : '$i ${i == 1 ? 'day' : 'days'}',
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _days = value ?? 1;
                    _result = null;
                  }),
                ),
                const SizedBox(height: 8),
                Text('How concerning does it seem? $_severity / 5'),
                Slider(
                  value: _severity.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  onChanged: (value) => setState(() {
                    _severity = value.round();
                    _result = null;
                  }),
                ),
                TextField(
                  controller: _notes,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Optional observations',
                    border: OutlineInputBorder(),
                  ),
                ),
                FilledButton(
                  onPressed: _saving || _selected.isEmpty ? null : _assess,
                  child: _saving
                      ? const CircularProgressIndicator()
                      : const Text('Get urgency guidance'),
                ),
                if (_result != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: _result!.urgency == 'emergency'
                        ? const Color(0xFFFFECE8)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _label(_result!.urgency),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(_result!.explanation),
                          const SizedBox(height: 8),
                          const Text(
                            'This is not a diagnosis and cannot replace an examination.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_result!.urgency != 'monitor')
                    FilledButton.tonal(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FindVetScreen(),
                        ),
                      ),
                      child: const Text('Find a veterinarian'),
                    ),
                  TextButton(
                    onPressed: _save,
                    child: const Text('Save this assessment to pet history'),
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Previous checks',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                StreamBuilder<List<HealthAssessment>>(
                  key: ValueKey('health-check-history-${selectedPet.id}'),
                  stream: HealthAssessmentRepository.instance
                      .watch(selectedPet.id!),
                  builder: (context, history) {
                    if (history.hasError) {
                      return const Text('Previous checks could not be loaded.');
                    }
                    if (!history.hasData) {
                      return const LinearProgressIndicator();
                    }
                    return Column(
                      children: [
                        for (final item in history.data!)
                          ListTile(
                            leading: const Icon(Icons.fact_check_outlined),
                            title: Text(_label(item.urgency)),
                            subtitle: Text(
                              '${item.createdAt.toLocal()} • ${item.symptoms.join(', ')}',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ));

  void _assess() => setState(() {
        _result = HealthTriageService.assess(
          symptoms: _selected,
          durationDays: _days,
          severity: _severity,
        );
      });

  Future<void> _save() async {
    Pet? selectedPet;
    for (final pet in _availablePets) {
      if (pet.id == _selectedPetId) {
        selectedPet = pet;
        break;
      }
    }
    if (selectedPet?.id == null || _result == null) return;

    setState(() => _saving = true);
    try {
      await HealthAssessmentRepository.instance.save(
        selectedPet!.id!,
        symptoms: _selected.toList(),
        durationDays: _days,
        severity: _severity,
        notes: _notes.text,
        urgency: _result!.urgency,
        explanation: _result!.explanation,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Health check saved to pet history.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save the health check: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _label(String urgency) => switch (urgency) {
        'emergency' => 'Emergency • act now',
        'contact_vet_soon' => 'Contact a veterinarian soon',
        _ => 'Monitor and record',
      };
}
