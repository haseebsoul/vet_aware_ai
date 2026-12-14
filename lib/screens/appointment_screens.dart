import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/appointment.dart';
import '../models/availability_slot.dart';
import '../models/veterinarian.dart';
import '../services/appointment_repository.dart';
import '../services/veterinarian_repository.dart';

class OwnerAppointmentsScreen extends StatelessWidget {
  const OwnerAppointmentsScreen({super.key});
  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(appBar: AppBar(title: const Text('My Appointments')), body: StreamBuilder<List<Appointment>>(stream: AppointmentRepository.instance.watchMine(), builder: (context, s) {
    if (s.hasError) return const Center(child: Text('Appointments could not be loaded.'));
    if (!s.hasData) return const Center(child: CircularProgressIndicator());
    if (s.data!.isEmpty) return const Center(child: Text('You do not have any appointment requests yet.'));
    final all = s.data!;
    final groups = <String, List<Appointment>>{
      'Pending': all.where((a) => a.status == 'requested').toList(),
      'Upcoming': all.where((a) => a.status == 'confirmed' && a.startAt.isAfter(DateTime.now())).toList(),
      'Past': all.where((a) => {'completed', 'no_show'}.contains(a.status) || (a.status == 'confirmed' && !a.endAt.isAfter(DateTime.now()))).toList(),
      'Cancelled or closed': all.where((a) => {'rejected', 'cancelled_by_owner', 'cancelled_by_vet'}.contains(a.status)).toList(),
    };
    return ListView(padding: const EdgeInsets.all(16), children: [for (final group in groups.entries) if (group.value.isNotEmpty) ...[Text(group.key, style: Theme.of(context).textTheme.titleMedium), for (final a in group.value) _AppointmentCard(appointment: a, owner: true)]]);
  })));
}

class VetDashboardScreen extends StatelessWidget {
  const VetDashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Vet Dashboard')), body: StreamBuilder<Veterinarian?>(stream: VeterinarianRepository.instance.watchMyProvider(), builder: (context, provider) {
    if (provider.hasError) return const Center(child: Text('Provider access could not be verified.'));
    if (!provider.hasData) return const Center(child: CircularProgressIndicator());
    final vet = provider.data;
    if (vet == null) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('A verified, active provider profile linked to this account is required to use the Vet Dashboard.', textAlign: TextAlign.center)));
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(vet.clinicName, style: Theme.of(context).textTheme.titleLarge), Text('Verified provider • ${vet.displayName}'), const SizedBox(height: 16),
      Wrap(spacing: 8, children: [FilledButton.icon(onPressed: () => _addSlot(context, vet), icon: const Icon(Icons.add), label: const Text('Add time')), OutlinedButton.icon(onPressed: () => _editProvider(context, vet), icon: const Icon(Icons.edit_outlined), label: const Text('Edit public profile'))]),
      const SizedBox(height: 12), Text('Appointment requests', style: Theme.of(context).textTheme.titleMedium),
      StreamBuilder<List<Appointment>>(stream: AppointmentRepository.instance.watchProvider(vet.id), builder: (context, appointments) {
        if (appointments.hasError) return const Text('Requests could not be loaded.');
        if (!appointments.hasData) return const LinearProgressIndicator();
        if (appointments.data!.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('No appointment requests yet.'));
        final all = appointments.data!;
        final groups = <String, List<Appointment>>{
          'Requests': all.where((a) => a.status == 'requested').toList(),
          'Upcoming confirmed': all.where((a) => a.status == 'confirmed' && a.startAt.isAfter(DateTime.now())).toList(),
          'Past visits': all.where((a) => {'completed', 'no_show'}.contains(a.status) || (a.status == 'confirmed' && !a.endAt.isAfter(DateTime.now()))).toList(),
          'Closed requests': all.where((a) => {'rejected', 'cancelled_by_owner', 'cancelled_by_vet'}.contains(a.status)).toList(),
        };
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final group in groups.entries) if (group.value.isNotEmpty) ...[Padding(padding: const EdgeInsets.only(top: 12), child: Text(group.key, style: Theme.of(context).textTheme.titleSmall)), for (final a in group.value) _AppointmentCard(appointment: a, owner: false)]]);
      }),
      const SizedBox(height: 20), Text('Availability', style: Theme.of(context).textTheme.titleMedium),
      StreamBuilder<List<AvailabilitySlot>>(stream: VeterinarianRepository.instance.watchProviderSlots(vet.id), builder: (context, slots) {
        if (slots.hasError) return const Text('Availability could not be loaded.');
        if (!slots.hasData) return const LinearProgressIndicator();
        final upcoming = slots.data!.where((s) => s.endAt.isAfter(DateTime.now())).toList();
        if (upcoming.isEmpty) return const Padding(padding: EdgeInsets.all(12), child: Text('No published appointment times.'));
        return Column(children: [for (final slot in upcoming) ListTile(title: Text(slot.startAt.toLocal().toString().substring(0, 16)), subtitle: Text(slot.status), trailing: slot.status == 'available' ? IconButton(tooltip: 'Mark unavailable', icon: const Icon(Icons.block), onPressed: () async { try { await VeterinarianRepository.instance.setSlotUnavailable(vet.id, slot); } catch (e) { if (context.mounted) _message(context, 'Could not change this slot: $e'); } }) : null)]);
      }),
    ]);
  }));

  Future<void> _addSlot(BuildContext context, Veterinarian vet) async {
    final now = DateTime.now().add(const Duration(hours: 1));
    final date = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 60)), initialDate: now);
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay(hour: now.hour, minute: now.minute < 30 ? 30 : 0));
    if (time == null || !context.mounted) return;
    try { await VeterinarianRepository.instance.addSlot(vet.id, DateTime(date.year, date.month, date.day, time.hour, time.minute)); if (context.mounted) _message(context, '30-minute availability added.'); }
    catch (e) { if (context.mounted) _message(context, 'Could not add availability: $e'); }
  }
  Future<void> _editProvider(BuildContext context, Veterinarian vet) async {
    final bio = TextEditingController(text: vet.bio), phone = TextEditingController(text: vet.phone), email = TextEditingController(text: vet.email), services = TextEditingController(text: vet.services.join(', '));
    final result = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(title: const Text('Edit public provider details'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: bio, maxLength: 2000, maxLines: 4, decoration: const InputDecoration(labelText: 'About the practice')), TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')), TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')), TextField(controller: services, decoration: const InputDecoration(labelText: 'Services (comma separated)'))])), actions: [TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Save'))]));
    if (result != true || !context.mounted) { bio.dispose(); phone.dispose(); email.dispose(); services.dispose(); return; }
    try { await VeterinarianRepository.instance.updateMyProvider(vetId: vet.id, bio: bio.text, phone: phone.text, email: email.text, services: services.text.split(',')); if (context.mounted) _message(context, 'Provider profile updated.'); }
    catch (e) { if (context.mounted) _message(context, 'Could not update profile: $e'); }
    finally { bio.dispose(); phone.dispose(); email.dispose(); services.dispose(); }
  }
  static void _message(BuildContext context, String text) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }
}

class _AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final bool owner;
  const _AppointmentCard({required this.appointment, required this.owner});
  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final title = owner ? '${a.vetNameSnapshot} • ${a.petNameSnapshot}' : 'Pet: ${a.petNameSnapshot}';
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), Text('${a.clinicNameSnapshot} • ${a.startAt.toLocal()}'), const SizedBox(height: 4), Text('Status: ${a.status.replaceAll('_', ' ')}'), Text('Reason: ${a.reason}'), if (a.providerResponse.isNotEmpty) Text('Veterinarian: ${a.providerResponse}'),
      Wrap(spacing: 8, children: [
        if (owner && {'requested', 'confirmed'}.contains(a.status) && a.startAt.isAfter(DateTime.now())) TextButton(onPressed: () => AppointmentRepository.instance.cancelByOwner(a).then((_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Appointment cancelled.'))); }).catchError((e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not cancel: $e'))); }), child: const Text('Cancel request')),
        if (!owner && a.status == 'requested') ...[
          TextButton(onPressed: () => _respond(context, a, 'rejected'), child: const Text('Reject')),
          FilledButton(onPressed: () => _respond(context, a, 'confirmed'), child: const Text('Confirm')),
        ],
        if (!owner && a.status == 'confirmed' && !a.endAt.isAfter(DateTime.now())) ...[
          TextButton(onPressed: () => _respond(context, a, 'no_show'), child: const Text('No-show')),
          FilledButton(onPressed: () => _respond(context, a, 'completed'), child: const Text('Complete')),
        ],
        if (!owner && a.status == 'confirmed' && a.startAt.isAfter(DateTime.now())) TextButton(onPressed: () => _respond(context, a, 'cancelled_by_vet'), child: const Text('Cancel visit')),
      ]),
    ])));
  }
  Future<void> _respond(BuildContext context, Appointment a, String status) async {
    var response = '';
    if (status == 'rejected' || status == 'cancelled_by_vet') {
      final controller = TextEditingController();
      final result = await showDialog<String>(context: context, builder: (dialog) => AlertDialog(title: Text(status == 'rejected' ? 'Decline request' : 'Cancel visit'), content: TextField(controller: controller, maxLength: 500, maxLines: 3, decoration: const InputDecoration(labelText: 'Message to owner (optional)')), actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Back')), FilledButton(onPressed: () => Navigator.pop(dialog, controller.text), child: const Text('Continue'))]));
      controller.dispose();
      if (result == null || !context.mounted) return;
      if (status == 'cancelled_by_vet' && result.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please include a reason for cancelling the visit.')));
        return;
      }
      response = result;
    }
    try { await AppointmentRepository.instance.respondAsProvider(a, status: status, response: response); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Appointment ${status.replaceAll('_', ' ')}.'))); }
    catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update appointment: $e'))); }
  }
}
