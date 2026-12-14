import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/user_profile.dart';
import '../services/profile_repository.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}
class _EditProfileScreenState extends State<EditProfileScreen> {
  final _name = TextEditingController(), _phone = TextEditingController(), _city = TextEditingController(), _area = TextEditingController();
  bool _initialized = false, _saving = false;
  @override
  void dispose() { _name.dispose(); _phone.dispose(); _city.dispose(); _area.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(appBar: AppBar(title: const Text('Personal information')), body: StreamBuilder<UserProfile?>(stream: ProfileRepository.instance.watchMine(), builder: (context, snapshot) {
    if (snapshot.hasError) return const Center(child: Text('Profile could not be loaded.'));
    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
    final p = snapshot.data!;
    if (!_initialized) { _initialized = true; _name.text = p.displayName; _phone.text = p.phone; _city.text = p.city; _area.text = p.area; }
    return ListView(padding: const EdgeInsets.all(20), children: [TextFormField(controller: _name, maxLength: 100, decoration: const InputDecoration(labelText: 'Full name')), TextFormField(initialValue: p.email, readOnly: true, decoration: const InputDecoration(labelText: 'Email')), TextFormField(controller: _phone, maxLength: 40, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')), TextFormField(controller: _city, maxLength: 100, decoration: const InputDecoration(labelText: 'City')), TextFormField(controller: _area, maxLength: 100, decoration: const InputDecoration(labelText: 'Area')), const SizedBox(height: 16), FilledButton(onPressed: _saving ? null : _save, child: _saving ? const CircularProgressIndicator() : const Text('Save profile'))]);
  })));
  Future<void> _save() async {
    setState(() => _saving = true);
    try { await ProfileRepository.instance.updateMine(displayName: _name.text, phone: _phone.text, city: _city.text, area: _area.text); if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved.'))); Navigator.pop(context); } }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save profile: $e'))); }
    finally { if (mounted) setState(() => _saving = false); }
  }
}
