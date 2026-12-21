import 'package:flutter/material.dart';

import '../data/doctors.dart';
import '../data/doctor_directory.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import 'booking_screen.dart';
import '../design_system/motion.dart';

/// Doctors / vets browsing — sample profiles, clearly labelled.
/// Ivory/burgundy listing style matching the rest of the app.
class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  final _search = TextEditingController();
  String _query = '';
  String _specialization = 'All';

  List<String> get _specializations => [
    'All',
    ...{for (final d in sampleDoctors) d.specialization},
  ];

  List<Doctor> get _filtered {
    final q = _query.trim().toLowerCase();
    return sampleDoctors.where((d) {
      if (_specialization != 'All' && d.specialization != _specialization) {
        return false;
      }
      if (q.isEmpty) return true;
      return d.name.toLowerCase().contains(q) ||
          d.specialization.toLowerCase().contains(q) ||
          d.clinic.toLowerCase().contains(q) ||
          d.qualification.toLowerCase().contains(q);
    }).toList()..sort((a, b) => b.rating.compareTo(a.rating));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doctors = _filtered;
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
                'Browse vet profiles and specialisations.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.palette.warningSoft,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(
                    color: context.palette.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: context.palette.warning,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.accent,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusPill,
                              ),
                            ),
                            child: const Text(
                              'SAMPLE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sample doctor profiles for demonstration. '
                            'Verify a vet\'s credentials before booking.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: context.palette.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search name, specialisation, clinic…',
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
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final spec in _specializations)
                      FilterPill(
                        label: spec,
                        selected: _specialization == spec,
                        onTap: () => setState(() => _specialization = spec),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (doctors.isEmpty)
                EmptyState(
                  icon: Icons.medical_services_outlined,
                  title: 'No sample doctors match',
                  message: 'Try a different search or specialisation.',
                  actionLabel: 'Clear filters',
                  onAction: () => setState(() {
                    _query = '';
                    _search.clear();
                    _specialization = 'All';
                  }),
                )
              else
                LayoutBuilder(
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
                        mainAxisExtent: 326,
                      ),
                      itemCount: doctors.length,
                      itemBuilder: (context, i) => ScrollReveal(
                        index: i,
                        child: DoctorCard(doctor: doctors[i]),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 28),
              Text('Public vet directory (${doctorDirectory.length})',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              const Text('Real professionals from public clinic pages, checked 2026-12-21. '
                  'Unclaimed profiles — not VetAware members; booking/chat unavailable until they join and verify.'),
              const SizedBox(height: 12),
              for (final d in doctorDirectory.where((d) =>
                  _query.isEmpty ||
                  '${d.name} ${d.clinic} ${d.city} ${d.qualification ?? ''}'
                      .toLowerCase()
                      .contains(_query.toLowerCase())))
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(child: Text(d.initials)),
                    title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text([
                      if (d.qualification != null) d.qualification!,
                      if (d.specialization != null) d.specialization!,
                      '${d.clinic} · ${d.city}',
                      d.status,
                      'Source: ${d.sourceUrl}',
                    ].join('\n')),
                    isThreeLine: true,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DoctorCard extends StatelessWidget {
  final Doctor doctor;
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
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    VetHero(
                      tag: VetHero.doctorTag(doctor.id),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPhoto,
                        ),
                        child: Image.asset(
                          doctor.imagePath,
                          width: double.infinity,
                          height: 116,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 116,
                            color: context.accentSoft,
                            child: const Icon(Icons.person_rounded, size: 44),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      right: 8,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusPill,
                            ),
                          ),
                          child: Text(
                            doctor.specialization,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: context.palette.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: context.accent,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusPill,
                          ),
                        ),
                        child: const Text(
                          'SAMPLE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: context.palette.star,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${doctor.rating} (${doctor.reviews})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.palette.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  doctor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: context.palette.ink,
                  ),
                ),
                Text(
                  '${doctor.qualification} · ${doctor.experienceYears} yrs exp',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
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
                        doctor.clinic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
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

class DoctorDetailScreen extends StatelessWidget {
  final Doctor doctor;
  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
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
              Stack(
                children: [
                  VetHero(
                    tag: VetHero.doctorTag(doctor.id),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      child: Image.asset(
                        doctor.imagePath,
                        width: double.infinity,
                        height: 320,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          height: 320,
                          color: context.accentSoft,
                          child: const Icon(Icons.person_rounded, size: 64),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.accent,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                      ),
                      child: const Text(
                        'SAMPLE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        doctor.specialization,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.palette.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                doctor.name,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 4),
              Text(
                doctor.qualification,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: context.palette.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoPill(
                    icon: Icons.star_rounded,
                    text: '${doctor.rating} · ${doctor.reviews} reviews',
                  ),
                  _InfoPill(
                    icon: Icons.work_rounded,
                    text: '${doctor.experienceYears} years experience',
                  ),
                  _InfoPill(
                    icon: Icons.local_hospital_rounded,
                    text: doctor.clinic,
                  ),
                  _InfoPill(
                    icon: Icons.schedule_rounded,
                    text: doctor.availability,
                  ),
                  _InfoPill(icon: Icons.payments_rounded, text: doctor.fee),
                ],
              ),
              const SizedBox(height: 20),
              Text('About', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(doctor.about, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 20),
              Text(
                'Qualifications & clinic',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  border: Border.all(color: context.palette.border),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    for (final line in [
                      doctor.qualification,
                      doctor.specialization,
                      '${doctor.experienceYears} years experience',
                      '${doctor.clinic} · ${doctor.availability}',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: context.accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                line,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sample profile for demonstration. Booking saves a demo '
                'appointment request — no real clinic is contacted.',
                style: TextStyle(
                  color: context.palette.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 22),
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

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoPill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: context.palette.chipFill,
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      border: Border.all(color: context.palette.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: icon == Icons.star_rounded
              ? context.palette.star
              : context.accentDeep,
        ),
        const SizedBox(width: 7),
        Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.palette.ink,
          ),
        ),
      ],
    ),
  );
}
