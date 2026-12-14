import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/care_reminder.dart';
import '../services/reminder_repository.dart';
import '../services/pet_repository.dart';

class RemindersScreen extends StatelessWidget {
  final String? petId;
  const RemindersScreen({super.key, this.petId});
  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(appBar: AppBar(title: const Text('Reminders')), floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('Add reminder')), body: StreamBuilder<List<CareReminder>>(stream: ReminderRepository.instance.watch(), builder: (context, snapshot) {
    if (snapshot.hasError) return const Center(child: Text('Reminders could not be loaded.'));
    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
    final items = snapshot.data!.where((r) => petId == null || r.petId == petId).toList();
    if (items.isEmpty) return const Center(child: Text('No care reminders yet.'));
    final now = DateTime.now();
    final groups = <String, List<CareReminder>>{'Overdue': [], 'Today': [], 'Upcoming': [], 'Completed': []};
    for (final r in items) {
      if (r.status != 'pending') { groups['Completed']!.add(r); continue; }
      final due = r.dueAt;
      if (due.isBefore(DateTime(now.year, now.month, now.day))) { groups['Overdue']!.add(r); }
      else if (due.year == now.year && due.month == now.month && due.day == now.day) { groups['Today']!.add(r); }
      else { groups['Upcoming']!.add(r); }
    }
    return ListView(padding: const EdgeInsets.all(16), children: [for (final entry in groups.entries) if (entry.value.isNotEmpty) ...[
      Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(entry.key, style: Theme.of(context).textTheme.titleMedium)),
      for (final r in entry.value) Card(child: ListTile(leading: const Icon(Icons.notifications_active_outlined), title: Text(r.title), subtitle: Text('${r.dueAt.toLocal()}${r.description.isNotEmpty ? '\n${r.description}' : ''}'), isThreeLine: r.description.isNotEmpty, onTap: r.status == 'pending' ? () => _add(context, r) : null, trailing: r.status == 'pending' ? PopupMenuButton<String>(onSelected: (action) { if (action == 'edit') { _add(context, r); } else { ReminderRepository.instance.setStatus(r.id!, action).catchError((_) {}); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'completed', child: Text('Mark complete')), PopupMenuItem(value: 'dismissed', child: Text('Dismiss'))]) : const Icon(Icons.check_circle_outline)))
    ]]);
  })));

  Future<void> _add(BuildContext context, [CareReminder? existing]) async {
    final pets = await PetRepository.instance.watchPets().first;
    if (!context.mounted) return;
    String? selectedPetId = existing?.petId ?? petId ?? (pets.isEmpty ? null : pets.first.id);
    final title = TextEditingController(text: existing?.title ?? ''), description = TextEditingController(text: existing?.description ?? '');
    DateTime due = existing?.dueAt ?? DateTime.now().add(const Duration(days: 1));
    String type = existing?.type ?? 'general';
    final result = await showDialog<CareReminder>(context: context, builder: (dialog) => StatefulBuilder(builder: (context, setState) => AlertDialog(title: Text(existing == null ? 'Add care reminder' : 'Edit reminder'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: title, maxLength: 100, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Reminder *')), if (pets.isNotEmpty) DropdownButtonFormField<String>(initialValue: selectedPetId, decoration: const InputDecoration(labelText: 'Pet'), items: pets.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(), onChanged: (v) => setState(() => selectedPetId = v)), TextField(controller: description, maxLength: 1000, decoration: const InputDecoration(labelText: 'Notes')), DropdownButtonFormField<String>(initialValue: type, items: const [DropdownMenuItem(value: 'general', child: Text('General care')), DropdownMenuItem(value: 'vaccination', child: Text('Vaccination')), DropdownMenuItem(value: 'medication', child: Text('Medication')), DropdownMenuItem(value: 'checkup', child: Text('Check-up')), DropdownMenuItem(value: 'grooming', child: Text('Grooming / prevention'))], onChanged: (v) => setState(() => type = v ?? 'general')), TextButton.icon(onPressed: () async { final d = await showDatePicker(context: context, initialDate: due, firstDate: DateTime.now().subtract(const Duration(days: 3650)), lastDate: DateTime.now().add(const Duration(days: 3650))); if (d != null) setState(() => due = d); }, icon: const Icon(Icons.event), label: Text('Due ${due.toLocal().toString().substring(0, 10)}'))])), actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')), FilledButton(onPressed: title.text.trim().isEmpty ? null : () => Navigator.pop(dialog, CareReminder(id: existing?.id, petId: selectedPetId, title: title.text, description: description.text, type: type, dueAt: due, status: existing?.status ?? 'pending')), child: const Text('Save'))])));
    title.dispose(); description.dispose();
    if (result == null) return;
    try { await ReminderRepository.instance.save(result); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reminder saved.'))); }
    catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save reminder: $e'))); }
  }
}
