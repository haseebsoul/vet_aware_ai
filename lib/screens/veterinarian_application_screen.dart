import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import '../models/veterinarian_application.dart';
import '../services/veterinarian_repository.dart';

class VeterinarianApplicationScreen extends StatefulWidget {
  const VeterinarianApplicationScreen({super.key});
  @override
  State<VeterinarianApplicationScreen> createState() => _VeterinarianApplicationScreenState();
}

class _VeterinarianApplicationScreenState extends State<VeterinarianApplicationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController(), _clinic = TextEditingController(), _quals = TextEditingController(), _license = TextEditingController(), _years = TextEditingController(), _city = TextEditingController(), _area = TextEditingController(), _address = TextEditingController(), _services = TextEditingController();
  bool _busy = false;
  @override
  void dispose() { for (final c in [_name, _phone, _clinic, _quals, _license, _years, _city, _area, _address, _services]) { c.dispose(); } super.dispose(); }
  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(appBar: AppBar(title: const Text('Veterinarian application')), body: StreamBuilder<VeterinarianApplication?>(stream: VeterinarianRepository.instance.watchMyApplication(), builder: (context, snapshot) {
    if (snapshot.hasError) return const Center(child: Text('Application status could not be loaded.'));
    final app = snapshot.data;
    if (app != null && app.status == 'pending') return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.pending_actions, size: 48), const SizedBox(height: 12), const Text('Your application is pending administrator review.', textAlign: TextAlign.center), if (app.submittedAt != null) Text('Submitted ${app.submittedAt!.toLocal()}')])));
    if (app != null && app.status == 'approved') return const Center(child: Text('Your provider profile has been approved. Open your Vet Dashboard from Profile.'));
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(app?.status == 'rejected' ? 'Your application was not approved. Update the details below to resubmit.' : 'Share your professional and practice details. Approval is completed by an administrator after external verification.', style: const TextStyle(height: 1.4)),
      const SizedBox(height: 16), Form(key: _form, child: Column(children: [
        _field(_name, 'Professional name *'), _field(_phone, 'Phone *', keyboard: TextInputType.phone), _field(_clinic, 'Clinic or practice *'), _field(_quals, 'Qualifications *', max: 3), _field(_license, 'License number (optional)'), _field(_years, 'Years of experience', keyboard: TextInputType.number), _field(_city, 'City'), _field(_area, 'Area'), _field(_address, 'Practice address', max: 2), _field(_services, 'Services or specialties (comma separated)', max: 2),
      ])), const SizedBox(height: 16), FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const CircularProgressIndicator() : Text(app == null ? 'Submit for review' : 'Resubmit application')),
    ]);
  })));
  Widget _field(TextEditingController c, String label, {TextInputType? keyboard, int max = 1}) => Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(controller: c, keyboardType: keyboard, maxLines: max, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()), validator: label.endsWith('*') && c.text.trim().isEmpty ? (_) => 'This field is required.' : null));
  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final years = int.tryParse(_years.text) ?? 0;
    setState(() => _busy = true);
    try {
      final user = VeterinarianRepository.instance;
      await user.submitApplication(VeterinarianApplication(displayName: _name.text, email: '', phone: _phone.text, clinicName: _clinic.text, qualifications: _quals.text, licenseNumber: _license.text, experienceYears: years, specialties: _services.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(), city: _city.text, area: _area.text, address: _address.text));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Application submitted for administrator review.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not submit application: $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }
}
