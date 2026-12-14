import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/availability_slot.dart';
import '../models/pet.dart';
import '../models/veterinarian.dart';
import '../services/appointment_repository.dart';
import '../services/pet_repository.dart';

class AppointmentBookingScreen extends StatefulWidget {
  final Veterinarian vet;
  final AvailabilitySlot slot;
  const AppointmentBookingScreen({super.key, required this.vet, required this.slot});
  @override
  State<AppointmentBookingScreen> createState() => _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  final _reason = TextEditingController();
  final _notes = TextEditingController();
  List<Pet> _pets = const [];
  Pet? _pet;
  bool _loading = true, _saving = false;
  String? _error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final pets = await PetRepository.instance.getPetsOnce(); if (!mounted) return; setState(() { _pets = pets; _pet = pets.isEmpty ? null : pets.first; _loading = false; }); }
    catch (_) { if (mounted) setState(() { _error = 'Your pets could not be loaded.'; _loading = false; }); }
  }
  @override
  void dispose() { _reason.dispose(); _notes.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(appBar: AppBar(title: const Text('Request appointment')), body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(20), children: [
    Text(widget.vet.displayName, style: Theme.of(context).textTheme.titleLarge), Text(widget.vet.clinicName), const SizedBox(height: 8),
    Text('Time: ${widget.slot.startAt.toLocal()}'), if (widget.vet.consultationFee != null) Text('Fee: ${widget.vet.currencyCode} ${widget.vet.consultationFee} • payable at the clinic'),
    const SizedBox(height: 20), if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
    if (_pets.isEmpty) const Text('Add a pet profile before requesting an appointment.'),
    if (_pets.isNotEmpty) DropdownButtonFormField<Pet>(initialValue: _pet, decoration: const InputDecoration(labelText: 'Pet'), items: _pets.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(), onChanged: (p) => setState(() => _pet = p)),
    const SizedBox(height: 12), TextField(controller: _reason, maxLength: 300, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Reason for visit *', border: OutlineInputBorder(), hintText: 'Briefly describe why you are visiting')), const SizedBox(height: 12),
    TextField(controller: _notes, maxLength: 1500, maxLines: 4, decoration: const InputDecoration(labelText: 'Notes (optional)', border: OutlineInputBorder())),
    const SizedBox(height: 18), FilledButton(onPressed: _saving || _pet == null || _reason.text.trim().isEmpty ? null : _submit, child: _saving ? const CircularProgressIndicator() : const Text('Review and request')),
    const Padding(padding: EdgeInsets.only(top: 12), child: Text('This creates a request. The visit is not confirmed until the veterinarian responds.', textAlign: TextAlign.center)),
  ])));

  Future<void> _submit() async {
    if (_pet == null || _reason.text.trim().isEmpty) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('Confirm request'), content: Text('${_pet!.name} • ${widget.vet.clinicName}\n${widget.slot.startAt.toLocal()}\n\nThis will request an in-person visit. No payment is collected in the app.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Request'))]));
    if (confirmed != true || !mounted) return;
    setState(() { _saving = true; _error = null; });
    try {
      await AppointmentRepository.instance.requestAppointment(vet: widget.vet, pet: _pet!, slot: widget.slot, reason: _reason.text, notes: _notes.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Appointment requested. Waiting for veterinarian response.')));
      Navigator.pop(context, true);
    } catch (e) { if (mounted) setState(() => _error = e is StateError || e is ArgumentError ? e.toString().replaceFirst('Bad state: ', '').replaceFirst('Invalid argument(s): ', '') : 'Could not submit the request. Check your connection and try again.'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
}
