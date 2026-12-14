import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/health_record.dart';
import '../models/pet.dart';
import '../services/health_record_repository.dart';

class HealthRecordsScreen extends StatelessWidget {
  final Pet pet;
  const HealthRecordsScreen({super.key, required this.pet});
  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(appBar: AppBar(title: Text('${pet.name} • Health history')), floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: const Text('Add record')), body: StreamBuilder<List<HealthRecord>>(stream: HealthRecordRepository.instance.watch(pet.id ?? ''), builder: (context, snapshot) {
    if (snapshot.hasError) return const Center(child: Text('Health history could not be loaded.'));
    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
    if (snapshot.data!.isEmpty) return const Center(child: Text('No health records yet. Add a vaccination, visit, medication note, allergy, weight, or other event.'));
    return ListView(padding: const EdgeInsets.all(16), children: [for (final record in snapshot.data!) Card(child: ListTile(leading: const Icon(Icons.medical_information_outlined), title: Text(record.title), subtitle: Text('${record.type} • ${record.recordedAt.toLocal().toString().substring(0, 10)}${record.description.isEmpty ? '' : '\n${record.description}'}'), isThreeLine: record.description.isNotEmpty, onTap: () => _edit(context, record), trailing: IconButton(tooltip: 'Delete record', icon: const Icon(Icons.delete_outline), onPressed: () => HealthRecordRepository.instance.delete(pet.id!, record.id!).catchError((_) {}))))]);
  })));

  Future<void> _edit(BuildContext context, [HealthRecord? record]) async {
    final title = TextEditingController(text: record?.title ?? ''), description = TextEditingController(text: record?.description ?? '');
    String type = record?.type ?? 'note';
    DateTime? dueAt = record?.dueAt;
    final result = await showDialog<HealthRecord>(context: context, builder: (dialog) => StatefulBuilder(builder: (context, setState) => AlertDialog(title: Text(record == null ? 'Add health record' : 'Edit health record'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [DropdownButtonFormField<String>(initialValue: type, decoration: const InputDecoration(labelText: 'Category'), items: const [DropdownMenuItem(value: 'vaccination', child: Text('Vaccination')), DropdownMenuItem(value: 'medication', child: Text('Medication')), DropdownMenuItem(value: 'checkup', child: Text('Veterinary check-up')), DropdownMenuItem(value: 'allergy', child: Text('Allergy')), DropdownMenuItem(value: 'procedure', child: Text('Procedure / surgery')), DropdownMenuItem(value: 'weight', child: Text('Weight')), DropdownMenuItem(value: 'note', child: Text('General note'))], onChanged: (v) => setState(() => type = v ?? 'note')), TextField(controller: title, maxLength: 100, decoration: const InputDecoration(labelText: 'Title')), TextField(controller: description, maxLength: 2000, maxLines: 3, decoration: const InputDecoration(labelText: 'Details')), TextButton.icon(onPressed: () async { final d = await showDatePicker(context: context, initialDate: dueAt ?? DateTime.now().add(const Duration(days: 30)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650))); if (d != null) setState(() => dueAt = d); }, icon: const Icon(Icons.event), label: Text(dueAt == null ? 'Optional reminder date' : 'Due ${dueAt!.toLocal().toString().substring(0, 10)}'))])), actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialog, HealthRecord(id: record?.id, type: type, title: title.text, description: description.text, recordedAt: record?.recordedAt ?? DateTime.now(), dueAt: dueAt)), child: const Text('Save'))])));
    title.dispose(); description.dispose();
    if (result == null) return;
    try { await HealthRecordRepository.instance.save(pet.id!, result); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Health record saved.'))); }
    catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save record: $e'))); }
  }
}
