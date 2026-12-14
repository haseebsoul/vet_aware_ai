import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/availability_slot.dart';
import '../models/veterinarian.dart';
import '../services/veterinarian_repository.dart';
import 'appointment_booking_screen.dart';

class VeterinarianDetailScreen extends StatelessWidget {
  final String vetId;
  const VeterinarianDetailScreen({super.key, required this.vetId});

  @override
  Widget build(BuildContext context) => VetAwareUiScope(child: Scaffold(
        appBar: AppBar(title: const Text('Veterinarian')),
        body: FutureBuilder<Veterinarian?>(future: VeterinarianRepository.instance.getById(vetId), builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Could not load this provider. Please try again.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final vet = snapshot.data;
          if (vet == null) return const Center(child: Text('This provider is not currently available.'));
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text(vet.displayName, style: Theme.of(context).textTheme.headlineSmall),
            if (vet.clinicName.isNotEmpty) Text(vet.clinicName, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8), const Chip(avatar: Icon(Icons.verified, color: Colors.green), label: Text('Verified provider')),
            for (final pair in <String, String>{'Qualifications': vet.qualifications, 'Experience': vet.experienceYears > 0 ? '${vet.experienceYears} years' : '', 'Location': [vet.area, vet.city, vet.address].where((e) => e.isNotEmpty).join(', '), 'Phone': vet.phone, 'Email': vet.email, 'Services': [...vet.services, ...vet.specialties].join(', '), 'Species': vet.speciesAccepted.join(', '), 'About': vet.bio}.entries)
              if (pair.value.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(pair.key, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 3), SelectableText(pair.value)])),
            if (vet.consultationFee != null) Text('Consultation fee: ${vet.currencyCode} ${vet.consultationFee} (payable at the clinic)'),
            if (vet.openingHours.isNotEmpty) ...[
              const SizedBox(height: 8), const Text('Opening hours', style: TextStyle(fontWeight: FontWeight.bold)),
              for (final entry in vet.openingHours.entries) Text('${entry.key}: ${entry.value}'),
            ],
            Wrap(spacing: 8, children: [
              if (vet.phone.trim().isNotEmpty) OutlinedButton.icon(onPressed: () => launchUrl(Uri(scheme: 'tel', path: vet.phone.trim())), icon: const Icon(Icons.call_outlined), label: const Text('Call clinic')),
              if (vet.email.trim().isNotEmpty && vet.email.contains('@')) OutlinedButton.icon(onPressed: () => launchUrl(Uri(scheme: 'mailto', path: vet.email.trim())), icon: const Icon(Icons.email_outlined), label: const Text('Email clinic')),
            ]),
            const SizedBox(height: 20), const Text('Available appointment times', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            StreamBuilder<List<AvailabilitySlot>>(stream: VeterinarianRepository.instance.watchAvailableSlots(vetId), builder: (context, slotsSnapshot) {
              if (slotsSnapshot.hasError) return const Padding(padding: EdgeInsets.all(12), child: Text('Availability could not be loaded.'));
              if (!slotsSnapshot.hasData) return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
              if (slotsSnapshot.data!.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('No appointment times are currently published.'));
              return Column(children: [for (final slot in slotsSnapshot.data!) Card(child: ListTile(leading: const Icon(Icons.schedule), title: Text(_format(slot.startAt)), subtitle: const Text('30-minute clinic visit'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppointmentBookingScreen(vet: vet, slot: slot))))) ]);
            }),
          ]);
        }),
      ));

  static String _format(DateTime time) => time.toLocal().toString().substring(0, 16);
}
