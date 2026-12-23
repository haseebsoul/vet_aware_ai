import 'package:material_ui/material_ui.dart';

import '../data/doctor_directory.dart';
import '../data/registered_doctor.dart';
import '../design_system/motion.dart';
import '../services/doctor_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../widgets/doctor_avatar.dart';
import '../widgets/doctor_photo_editor.dart';
import 'booking_screen.dart';

/// Doctors & vets.
///
/// Two honest sections:
/// 1. Registered on VetAware — real, admin-verified accounts from
///    Firestore `doctors/{uid}` (DoctorRepository filters out
///    unverified registrations); only verified doctors can be booked
///    in-app, matching the Firestore appointment-create rule.
///    Honest empty state when none are verified yet. Their avatar is
///    their own uploaded photo when they have set one, otherwise a
///    clearly-labelled illustrative emblem — never a stock photo.
/// 2. Public directory — 24 sourced, unclaimed profiles transcribed
///    from public clinic pages (docs/DOCTOR_DIRECTORY_SOURCES.md).
///    They are not VetAware members, so there is no booking/chat
///    button for them; the source link is shown instead, and their
///    avatar is generated illustrative artwork (initials + paw
///    emblem), explicitly labelled as not a photo of the doctor.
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
      backgroundColor: const Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3F0),
        foregroundColor: const Color(0xFF282828),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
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
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: Color(0xFFE2DED8)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: Color(0xFFE2DED8)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Registered on VetAware',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Verified doctors with a VetAware account. Booking '
                    'requests go straight to them; doctors still pending '
                    'verification cannot be booked.',
                    style: TextStyle(color: Color(0xFF76716C)),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<RegisteredDoctor>>(
                    stream: DoctorRepository.watchRegistered(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting &&
                          !snap.hasData) {
                        return const SkeletonList(count: 2);
                      }
                      final registered =
                          (snap.data ?? const <RegisteredDoctor>[])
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
                              : c.maxWidth >= 340
                              ? 2
                              : 1;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                  mainAxisExtent: 316,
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
                  Text(
                    'Real professionals from public clinic pages, checked '
                    '2026-12-21. Public directory profile — not yet on '
                    'VetAware, so booking and chat open once they join and '
                    'verify. Contact the clinic directly meanwhile. '
                    'Avatars are illustrative artwork, not photos.',
                    style: TextStyle(color: Color(0xFF76716C)),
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
                    LayoutBuilder(
                      builder: (context, c) {
                        if (c.maxWidth < 820) {
                          return Column(
                            children: [
                              for (var i = 0; i < directory.length; i++) ...[
                                ScrollReveal(
                                  index: i,
                                  child: DirectoryDoctorCard(
                                    doctor: directory[i],
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ],
                          );
                        }
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                mainAxisExtent: 168,
                              ),
                          itemCount: directory.length,
                          itemBuilder: (context, i) => ScrollReveal(
                            index: i,
                            child: DirectoryDoctorCard(doctor: directory[i]),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Card for a registered VetAware doctor (bookable). Shows the
/// doctor's own uploaded photo when present, else the illustrative
/// emblem; the verified seal only for admin-verified doctors.
class DoctorCard extends StatelessWidget {
  final RegisteredDoctor doctor;
  const DoctorCard({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Card(
        color: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(
              builder: (_) => DoctorDetailScreen(doctor: doctor),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 92,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFDCD1ED), Color(0xFFEDE9E3)],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -18,
                      top: -26,
                      child: Icon(
                        Icons.pets_rounded,
                        size: 96,
                        color: Color(0xFF171717).withValues(alpha: 0.10),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      bottom: 12,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Hero(
                            tag: 'doctor-avatar-${doctor.id}',
                            child: DoctorPhotoAvatar(
                              seed: doctor.id,
                              initials: doctor.initials,
                              photoBytes: doctor.photoBytes,
                              size: 64,
                            ),
                          ),
                          if (doctor.verified)
                            const Positioned(
                              right: -4,
                              bottom: -4,
                              child: VerifiedBadge(compact: true),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (doctor.verified)
                        const VerifiedBadge()
                      else
                        const DoctorInfoChip(
                          icon: Icons.hourglass_top_rounded,
                          label: 'Pending verification',
                        ),
                      const SizedBox(height: 8),
                      Text(
                        doctor.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF282828),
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
                              color: Color(0xFF76716C),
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
                      Row(
                        children: [
                          if (doctor.fee.isNotEmpty)
                            Expanded(
                              child: Text(
                                doctor.fee,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF282828),
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          Text(
                            'View profile',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF282828),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: Color(0xFF282828),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Detail for a registered doctor, with the booking entry point. The
/// doctor themself additionally gets the profile-photo editor.
class DoctorDetailScreen extends StatefulWidget {
  final RegisteredDoctor doctor;
  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  State<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends State<DoctorDetailScreen> {
  late RegisteredDoctor _doctor = widget.doctor;

  @override
  Widget build(BuildContext context) {
    final doctor = _doctor;
    final isOwn = doctor.id == FirebaseAuthService.uid;
    final lines = <(IconData, String, String)>[
      if (doctor.qualification.isNotEmpty)
        (Icons.school_rounded, 'Qualification', doctor.qualification),
      if (doctor.specialization.isNotEmpty)
        (
          Icons.medical_services_rounded,
          'Specialisation',
          doctor.specialization,
        ),
      if (doctor.clinic.isNotEmpty)
        (
          Icons.local_hospital_rounded,
          'Clinic',
          doctor.city.isEmpty
              ? doctor.clinic
              : '${doctor.clinic} · ${doctor.city}',
        ),
      if (doctor.availability.isNotEmpty)
        (Icons.schedule_rounded, 'Availability', doctor.availability),
      if (doctor.fee.isNotEmpty)
        (Icons.payments_rounded, 'Consultation fee', doctor.fee),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3F0),
        foregroundColor: const Color(0xFF282828),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileHeader(
                    avatar: Hero(
                      tag: 'doctor-avatar-${doctor.id}',
                      child: DoctorPhotoAvatar(
                        seed: doctor.id,
                        initials: doctor.initials,
                        photoBytes: doctor.photoBytes,
                        size: 104,
                      ),
                    ),
                    verified: doctor.verified,
                    name: doctor.name,
                    subtitle: doctor.specialization,
                    badges: [
                      if (doctor.verified)
                        const VerifiedBadge()
                      else
                        const DoctorInfoChip(
                          icon: Icons.hourglass_top_rounded,
                          label: 'Registered · awaiting verification',
                        ),
                      if (!doctor.hasPhoto)
                        const DoctorInfoChip(
                          icon: Icons.brush_outlined,
                          label: 'Illustrative avatar',
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (lines.isNotEmpty) _InfoCard(lines: lines),
                  if (doctor.about.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      'About',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      doctor.about,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                  if (isOwn) ...[
                    const SizedBox(height: 18),
                    DoctorPhotoEditor(
                      doctor: doctor,
                      onChanged: (d) => setState(() => _doctor = d),
                    ),
                  ],
                  const SizedBox(height: 22),
                  // Booking is verified-only (and never self-booking),
                  // mirroring the Firestore appointment-create rule. The
                  // repository already filters unverified doctors out of
                  // the list; this guards a directly-opened profile too.
                  if (doctor.verified && !isOwn)
                    PressScale(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          VetPageRoute<void>(
                            builder: (_) =>
                                BookAppointmentScreen(doctor: doctor),
                          ),
                        ),
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: const Text('Request Appointment'),
                      ),
                    )
                  else
                    StatusBanner(
                      text: isOwn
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
                  if (!doctor.hasPhoto) ...[
                    const SizedBox(height: 12),
                    Text(
                      'The avatar above is illustrative artwork, not a '
                      'photo of ${doctor.name}.',
                      style: TextStyle(
                        color: Color(0xFF76716C),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Card for an unclaimed public-directory profile. No booking action:
/// the doctor has no VetAware account yet. The avatar is generated
/// illustrative artwork and is labelled as such.
class DirectoryDoctorCard extends StatelessWidget {
  final DirectoryDoctor doctor;
  const DirectoryDoctorCard({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final d = doctor;
    return PressScale(
      child: Card(
        color: Colors.white,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(
              builder: (_) => DirectoryDoctorDetailScreen(doctor: d),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Hero(
                  tag: 'directory-avatar-${d.id}',
                  child: IllustrativeVetAvatar(
                    seed: d.id,
                    initials: d.initials,
                    size: 68,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF282828),
                        ),
                      ),
                      if (d.specialization != null)
                        Text(
                          d.specialization!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.local_hospital_rounded,
                            size: 14,
                            color: Color(0xFF76716C),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${d.clinic} · ${d.city}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      const Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          DoctorInfoChip(
                            icon: Icons.brush_outlined,
                            label: 'Illustrative avatar',
                          ),
                          DoctorInfoChip(
                            icon: Icons.public_rounded,
                            label: 'Not yet on VetAware',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Color(0xFF76716C)),
              ],
            ),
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
    final lines = <(IconData, String, String)>[
      if (d.qualification != null)
        (Icons.school_rounded, 'Qualification', d.qualification!),
      if (d.specialization != null)
        (Icons.medical_services_rounded, 'Specialisation', d.specialization!),
      (Icons.local_hospital_rounded, 'Clinic', '${d.clinic} · ${d.city}'),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3F0),
        foregroundColor: const Color(0xFF282828),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileHeader(
                    avatar: Hero(
                      tag: 'directory-avatar-${d.id}',
                      child: IllustrativeVetAvatar(
                        seed: d.id,
                        initials: d.initials,
                        size: 104,
                      ),
                    ),
                    verified: false,
                    name: d.name,
                    subtitle: d.specialization ?? '',
                    badges: const [
                      DoctorInfoChip(
                        icon: Icons.public_rounded,
                        label: 'Public directory — not yet on VetAware',
                      ),
                      DoctorInfoChip(
                        icon: Icons.brush_outlined,
                        label: 'Illustrative avatar',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _InfoCard(lines: lines),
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
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(22)),
                    ),
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.link_rounded,
                                size: 18,
                                color: Color(0xFF282828),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Source',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF282828),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            'Source (checked ${d.dateChecked}): ${d.sourceUrl}',
                            style: TextStyle(
                              color: Color(0xFF76716C),
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'The avatar above is illustrative artwork '
                            'generated for this listing — it is not a '
                            'photo of ${d.name}, and no photo from the '
                            'source page is used.',
                            style: TextStyle(
                              color: Color(0xFF76716C),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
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
        ),
      ),
    );
  }
}

/// Gradient profile header shared by registered + directory detail:
/// big avatar (with verified seal when applicable), name, subtitle
/// and honest status badges.
class _ProfileHeader extends StatelessWidget {
  final Widget avatar;
  final bool verified;
  final String name;
  final String subtitle;
  final List<Widget> badges;

  const _ProfileHeader({
    required this.avatar,
    required this.verified,
    required this.name,
    required this.subtitle,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDCD1ED), Color(0xFFEDE9E3)],
        ),
        border: Border.all(color: Color(0xFFE2DED8)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -34,
            child: Icon(
              Icons.pets_rounded,
              size: 140,
              color: Color(0xFF171717).withValues(alpha: 0.08),
            ),
          ),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth >= 520;
              final text = Column(
                crossAxisAlignment: wide
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(
                    name,
                    textAlign: wide ? TextAlign.start : TextAlign.center,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      textAlign: wide ? TextAlign.start : TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: wide
                        ? WrapAlignment.start
                        : WrapAlignment.center,
                    children: badges,
                  ),
                ],
              );
              final avatarStack = Stack(
                clipBehavior: Clip.none,
                children: [
                  avatar,
                  if (verified)
                    const Positioned(
                      right: -4,
                      bottom: -4,
                      child: VerifiedBadge(compact: true),
                    ),
                ],
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    avatarStack,
                    const SizedBox(width: 20),
                    Expanded(child: text),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: avatarStack),
                  const SizedBox(height: 16),
                  text,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Labelled info rows in a card (qualification, clinic, fee, …).
class _InfoCard extends StatelessWidget {
  final List<(IconData, String, String)> lines;
  const _InfoCard({required this.lines});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(
          children: [
            for (var i = 0; i < lines.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Color(0xFFDCD1ED),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        lines[i].$1,
                        size: 18,
                        color: Color(0xFF282828),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lines[i].$2,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: Color(0xFF76716C),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lines[i].$3,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF282828),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i != lines.length - 1)
                Divider(height: 1, color: Color(0xFFE2DED8)),
            ],
          ],
        ),
      ),
    );
  }
}
