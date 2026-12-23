import 'package:material_ui/material_ui.dart';

import '../data/doctor_directory.dart';
import '../data/registered_doctor.dart';
import '../design_system/motion.dart';
import '../services/doctor_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import 'booking_screen.dart';

/// Doctors & vets.
///
/// Two honest sections:
/// 1. Registered on VetAware — real, admin-verified accounts from
///    Firestore `doctors/{uid}` (DoctorRepository filters out
///    unverified registrations); only verified doctors can be booked
///    in-app, matching the Firestore appointment-create rule.
///    Honest empty state when none are verified yet.
/// 2. Public directory — 24 sourced, unclaimed profiles transcribed
///    from public clinic pages (docs/DOCTOR_DIRECTORY_SOURCES.md).
///    They are not VetAware members, so there is no booking/chat
///    button for them; the source link is shown instead.
class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  final _search = TextEditingController();
  String _query = '';

  bool _matches(String haystack) =>
      _query.trim().isEmpty ||
      haystack.toLowerCase().contains(_query.trim().toLowerCase());

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final directory = doctorDirectory
        .where(
          (d) => _matches(
            '${d.name} ${d.clinic} ${d.city} ${d.qualification ?? ''} '
            '${d.specialization ?? ''}',
          ),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctors & Vets'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'My appointments',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => Navigator.of(context).push(
              VetPageRoute<void>(builder: (_) => const MyAppointmentsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Find a vet',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Book a doctor registered on VetAware, or browse the '
                'public directory of clinics near you.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search name, specialisation, clinic, city…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() {
                            _search.clear();
                            _query = '';
                          }),
                        ),
                  filled: true,
                  fillColor: BColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: BColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: BColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Registered on VetAware',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text(
                'Verified doctors with a VetAware account. Booking '
                'requests go straight to them; doctors still pending '
                'verification cannot be booked.',
                style: TextStyle(color: BColors.muted),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<RegisteredDoctor>>(
                stream: DoctorRepository.watchRegistered(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const SkeletonList(count: 2);
                  }
                  final registered = (snap.data ?? const <RegisteredDoctor>[])
                      .where(
                        (d) => _matches(
                          '${d.name} ${d.specialization} ${d.clinic} '
                          '${d.city} ${d.qualification}',
                        ),
                      )
                      .toList();
                  if (registered.isEmpty) {
                    return EmptyState(
                      icon: Icons.medical_services_outlined,
                      title: FirebaseAuthService.isSignedIn
                          ? 'No verified doctors yet'
                          : 'Sign in to see registered doctors',
                      message: FirebaseAuthService.isSignedIn
                          ? 'No verified doctor is available on VetAware '
                                'yet, so in-app booking is not available. '
                                'You can still browse the public directory '
                                'below and contact a clinic directly.'
                          : 'Registered doctors and in-app booking are '
                                'available after sign-in. The public '
                                'directory below is open to everyone.',
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth >= 900
                          ? 4
                          : c.maxWidth >= 600
                          ? 3
                          : 2;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: 300,
                        ),
                        itemCount: registered.length,
                        itemBuilder: (context, i) => ScrollReveal(
                          index: i,
                          child: DoctorCard(doctor: registered[i]),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 28),
              Text(
                'Public vet directory (${doctorDirectory.length})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text(
                'Real professionals from public clinic pages, checked '
                '2026-12-21. Public directory profile — not yet on '
                'VetAware, so booking and chat open once they join and '
                'verify. Contact the clinic directly meanwhile.',
                style: TextStyle(color: BColors.muted),
              ),
              const SizedBox(height: 12),
              if (directory.isEmpty)
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No directory doctors match',
                  message: 'Try a different search.',
                  actionLabel: 'Clear search',
                  onAction: () => setState(() {
                    _query = '';
                    _search.clear();
                  }),
                )
              else
                for (final d in directory) ...[
                  DirectoryDoctorCard(doctor: d),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Card for a registered VetAware doctor (bookable).
class DoctorCard extends StatelessWidget {
  final RegisteredDoctor doctor;
  const DoctorCard({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(
              builder: (_) => DoctorDetailScreen(doctor: doctor),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: context.accentSoft,
                  child: Text(
                    doctor.initials,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: context.accentDeep,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                StatusBadge(label: doctor.verified ? 'VERIFIED' : 'REGISTERED'),
                const SizedBox(height: 8),
                Text(
                  doctor.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.palette.ink,
                  ),
                ),
                if (doctor.specialization.isNotEmpty)
                  Text(
                    doctor.specialization,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                if (doctor.clinic.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.local_hospital_rounded,
                        size: 14,
                        color: context.palette.muted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          doctor.city.isEmpty
                              ? doctor.clinic
                              : '${doctor.clinic} · ${doctor.city}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
                const Spacer(),
                if (doctor.fee.isNotEmpty)
                  Text(
                    doctor.fee,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.accentDeep,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Detail for a registered doctor, with the booking entry point.
class DoctorDetailScreen extends StatelessWidget {
  final RegisteredDoctor doctor;
  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final lines = <(IconData, String)>[
      if (doctor.qualification.isNotEmpty)
        (Icons.school_rounded, doctor.qualification),
      if (doctor.specialization.isNotEmpty)
        (Icons.medical_services_rounded, doctor.specialization),
      if (doctor.clinic.isNotEmpty)
        (
          Icons.local_hospital_rounded,
          doctor.city.isEmpty
              ? doctor.clinic
              : '${doctor.clinic} · ${doctor.city}',
        ),
      if (doctor.availability.isNotEmpty)
        (Icons.schedule_rounded, doctor.availability),
      if (doctor.fee.isNotEmpty) (Icons.payments_rounded, doctor.fee),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Profile'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: context.accentSoft,
                child: Text(
                  doctor.initials,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: context.accentDeep,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                doctor.name,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(label: doctor.statusLabel.toUpperCase()),
              ),
              const SizedBox(height: 18),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(line.$1, size: 18, color: context.accentDeep),
                      const SizedBox(width: 10),
                      Expanded(child: Text(line.$2)),
                    ],
                  ),
                ),
              if (doctor.about.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('About', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  doctor.about,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
              const SizedBox(height: 22),
              // Booking is verified-only (and never self-booking),
              // mirroring the Firestore appointment-create rule. The
              // repository already filters unverified doctors out of
              // the list; this guards a directly-opened profile too.
              if (doctor.verified && doctor.id != FirebaseAuthService.uid)
                PressScale(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      VetPageRoute<void>(
                        builder: (_) => BookAppointmentScreen(doctor: doctor),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: const Text('Request Appointment'),
                  ),
                )
              else
                StatusBanner(
                  text: doctor.id == FirebaseAuthService.uid
                      ? 'This is your own doctor profile, so you cannot '
                            'book an appointment with yourself.'
                      : 'This doctor is still pending verification, so '
                            'in-app booking is not available yet.',
                ),
              const SizedBox(height: 12),
              PressScale(
                child: OutlinedButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Back to doctors'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card for an unclaimed public-directory profile. No booking action:
/// the doctor has no VetAware account yet.
class DirectoryDoctorCard extends StatelessWidget {
  final DirectoryDoctor doctor;
  const DirectoryDoctorCard({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final d = doctor;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(child: Text(d.initials)),
        title: Text(
          d.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            if (d.qualification != null) d.qualification!,
            if (d.specialization != null) d.specialization!,
            '${d.clinic} · ${d.city}',
            'Public directory profile — not yet on VetAware',
          ].join('\n'),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          VetPageRoute<void>(
            builder: (_) => DirectoryDoctorDetailScreen(doctor: d),
          ),
        ),
      ),
    );
  }
}

class DirectoryDoctorDetailScreen extends StatelessWidget {
  final DirectoryDoctor doctor;
  const DirectoryDoctorDetailScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final d = doctor;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Directory Profile'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CircleAvatar(radius: 44, child: Text(d.initials)),
              const SizedBox(height: 16),
              Text(d.name, style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 6),
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(
                  label: 'PUBLIC DIRECTORY — NOT YET ON VETAWARE',
                ),
              ),
              const SizedBox(height: 18),
              if (d.qualification != null) Text(d.qualification!),
              if (d.specialization != null) ...[
                const SizedBox(height: 8),
                Text(d.specialization!),
              ],
              const SizedBox(height: 8),
              Text('${d.clinic} · ${d.city}'),
              const SizedBox(height: 16),
              const StatusBanner(
                text:
                    'This profile comes from a public clinic page and '
                    'has not been claimed on VetAware yet, so in-app '
                    'booking and chat are not available. Please contact '
                    'the clinic directly, and verify current affiliation '
                    'before visiting.',
              ),
              const SizedBox(height: 16),
              SelectableText(
                'Source (checked ${d.dateChecked}): ${d.sourceUrl}',
                style: const TextStyle(color: BColors.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 22),
              OutlinedButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to doctors'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
