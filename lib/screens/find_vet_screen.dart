import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/veterinarian.dart';
import '../services/veterinarian_repository.dart';
import 'veterinarian_detail_screen.dart';

class FindVetScreen extends StatefulWidget {
  const FindVetScreen({super.key});
  @override
  State<FindVetScreen> createState() => _FindVetScreenState();
}

class _FindVetScreenState extends State<FindVetScreen> {
  final _search = TextEditingController();
  String? _species;
  String? _service;
  static const _speciesOptions = ['dog', 'cat', 'bird', 'rabbit', 'other'];
  static const _serviceOptions = ['Vaccination', 'Dental care', 'Surgery', 'Diagnostics', 'Wellness exam'];
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(
        appBar: AppBar(title: const Text('Find a Vet')),
        body: Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: TextField(controller: _search, decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Name, clinic or area', suffixIcon: IconButton(onPressed: () => setState(_search.clear), icon: const Icon(Icons.close))), onChanged: (_) => setState(() {}))),
          SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
            for (final item in _speciesOptions) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(label: Text(item), selected: _species == item, onSelected: (on) => setState(() => _species = on ? item : null))),
            for (final item in _serviceOptions) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(label: Text(item), selected: _service == item, onSelected: (on) => setState(() => _service = on ? item : null))),
            if (_service != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: InputChip(label: Text(_service!), onDeleted: () => setState(() => _service = null))),
            if (_species != null || _service != null) TextButton(onPressed: () => setState(() { _species = null; _service = null; }), child: const Text('Reset')),
          ])),
          Expanded(child: StreamBuilder<List<Veterinarian>>(
            stream: VeterinarianRepository.instance.watchDirectory(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return _state('Directory could not be loaded.', action: TextButton(onPressed: () => setState(() {}), child: const Text('Retry')));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final query = _search.text.trim().toLowerCase();
              final vets = snapshot.data!.where((v) {
                final text = '${v.displayName} ${v.clinicName} ${v.city} ${v.area}'.toLowerCase();
                return (query.isEmpty || text.contains(query)) && (_species == null || v.speciesAccepted.any((e) => e.toLowerCase() == _species)) && (_service == null || [...v.services, ...v.specialties].any((e) => e.toLowerCase() == _service!.toLowerCase()));
              }).toList();
              if (vets.isEmpty) return _state(snapshot.data!.isEmpty ? 'No verified veterinarians are listed yet. Please check again later.' : 'No providers match these filters.');
              return ListView.builder(itemCount: vets.length, padding: const EdgeInsets.all(16), itemBuilder: (context, index) {
                final vet = vets[index];
                return Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.local_hospital_outlined)), title: Text(vet.displayName), subtitle: Text([vet.clinicName, [vet.area, vet.city].where((s) => s.isNotEmpty).join(', ')].where((s) => s.isNotEmpty).join(' • ')), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VeterinarianDetailScreen(vetId: vet.id)))));
              });
            },
          )),
        ]),
      ));

  Widget _state(String text, {Widget? action}) => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.search_off, size: 38), const SizedBox(height: 12), Text(text, textAlign: TextAlign.center), ?action])));
}
