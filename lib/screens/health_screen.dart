import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';
import '../services/ai_provider.dart';
import '../services/health_check_service.dart';
import '../services/pet_repository.dart';
import 'ai_chat_screen.dart';
import 'check_screen.dart';
import 'messages_screen.dart';
import 'notifications_screen.dart';
import 'shared_reports_screen.dart';
import '../design_system/motion.dart';
import '../widgets/pet_image.dart';
import '../data/doctor_directory.dart';
import '../widgets/doctor_avatar.dart';
import 'doctors_screen.dart';
import 'slice5_screens.dart';
import 'statistics_screen.dart';
import 'store_screen.dart';

/// Health hub: AI care front and centre, the existing guided health
/// check, a records timeline built from the user's real pets, and
/// vaccination reminders derived from those records (nothing invented —
/// pets without records show an honest empty state).
class HealthScreen extends StatelessWidget {
  final Stream<List<Pet>>? petsStream;
  final List<Pet>? initialPets;
  final AiService? aiService;

  const HealthScreen({
    super.key,
    this.petsStream,
    this.initialPets,
    this.aiService,
  });

  @override
  Widget build(BuildContext context) {
    final service = aiService ?? AiService();
    // Reference composition: centred title flanked by white circle
    // buttons, the "How can I help?" white card with four pastel pill
    // rows, then image-left veterinary listing cards. AI care, the
    // guided check, messages, records and reminders follow below so
    // every existing function stays reachable.
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F3F0),
        foregroundColor: const Color(0xFF282828),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Navigator.of(context).canPop()
            ? Padding(
                padding: const EdgeInsets.only(left: 12),
                child: _circleButton(
                  tooltip: 'Back',
                  icon: Icons.arrow_back_rounded,
                  onPressed: () => Navigator.maybePop(context),
                ),
              )
            : null,
        title: const Text(
          'Health',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          const NotificationBellButton(),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: PopupMenuButton<String>(
              tooltip: 'More',
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              icon: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.more_horiz_rounded,
                  color: Color(0xFF282828),
                ),
              ),
              onSelected: (value) {
                if (value == 'statistics') {
                  Navigator.of(context).push(
                    VetPageRoute<void>(
                      builder: (_) => const StatisticsScreen(),
                    ),
                  );
                } else if (value == 'reports') {
                  Navigator.of(context).push(
                    VetPageRoute<void>(
                      builder: (_) => const SharedReportsScreen(),
                    ),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'statistics', child: Text('Statistics')),
                PopupMenuItem(value: 'reports', child: Text('Shared reports')),
              ],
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
              ScrollReveal(child: _howCanIHelp(context)),
              const SizedBox(height: 26),
              const Text(
                'Veterinary clinics',
                style: TextStyle(
                  color: Color(0xFF282828),
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'From the public directory — not yet on VetAware, so '
                'contact the clinic directly. Avatars are illustrative.',
                style: TextStyle(color: Color(0xFF76716C), fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              for (final doctor in doctorDirectory.take(3)) ...[
                _clinicListingCard(context, doctor),
                const SizedBox(height: 12),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    VetPageRoute<void>(builder: (_) => const DoctorsScreen()),
                  ),
                  child: const Text('See all doctors & vets'),
                ),
              ),
              const SizedBox(height: 10),
              ScrollReveal(child: _aiCareCard(context, service)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _entryCard(
                      context,
                      icon: Icons.fact_check_rounded,
                      title: 'Health check',
                      subtitle: '3-step guided check',
                      onTap: () => Navigator.of(context).push(
                        VetPageRoute<void>(
                          builder: (_) => Scaffold(
                            backgroundColor: const Color(0xFFF4F3F0),
                            appBar: AppBar(
                              backgroundColor: const Color(0xFFF4F3F0),
                              foregroundColor: const Color(0xFF282828),
                              surfaceTintColor: Colors.transparent,
                              elevation: 0,
                              centerTitle: true,
                              title: const Text('Health check'),
                            ),
                            body: const CheckScreen(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _entryCard(
                      context,
                      icon: Icons.forum_rounded,
                      title: 'Messages',
                      subtitle: 'Chat with a vet',
                      onTap: () => Navigator.of(context).push(
                        VetPageRoute<void>(
                          builder: (_) => const MessagesScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              if (initialPets != null)
                ScrollReveal(
                  index: 2,
                  child: _recordsAndReminders(context, initialPets!),
                )
              else
                StreamBuilder<List<Pet>>(
                  stream: petsStream ?? PetRepository.instance.watchPets(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const SkeletonList(
                        count: 2,
                        padding: EdgeInsets.zero,
                      );
                    }
                    if (snapshot.hasError) {
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(22)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            'Could not load your pets: ${snapshot.error}',
                          ),
                        ),
                      );
                    }
                    return ScrollReveal(
                      index: 2,
                      child: _recordsAndReminders(
                        context,
                        snapshot.data ?? const [],
                      ),
                    );
                  },
                ),
              const SizedBox(height: 24),
              Text(
                HealthCheckService.disclaimer,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, color: const Color(0xFF282828), size: 20),
          onPressed: onPressed,
        ),
      ),
    );
  }

  /// Image-left listing card for one real public-directory clinic
  /// (reference listing structure). The avatar is the labelled
  /// illustrative emblem used across the directory — never a photo
  /// of the doctor — and tapping opens Doctors & Vets, where the
  /// full sourced profile and its honest status live.
  Widget _clinicListingCard(BuildContext context, DirectoryDoctor doctor) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.of(context)
            .push(VetPageRoute<void>(builder: (_) => const DoctorsScreen())),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IllustrativeVetAvatar(
                seed: doctor.id,
                initials: doctor.initials,
                size: 84,
                radius: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.clinic,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF282828),
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      doctor.specialization == null
                          ? doctor.name
                          : '${doctor.name} · ${doctor.specialization}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF76716C),
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 15,
                          color: Color(0xFF76716C),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            doctor.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF76716C),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aiCareCard(BuildContext context, AiService service) {
    return PressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(builder: (_) => AiChatScreen(service: service)),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF171717), Color(0xFF282828)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'AI CARE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ask about symptoms,\nfeeding or behaviour',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  service.statusLabel,
                  style: const TextStyle(
                    color: Color(0xE6FFFFFF),
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _entryCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScale(
      child: Card(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Color(0xFFDCD1ED),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Color(0xFF282828)),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Reference "How can I help?" pastel rows with black circle arrows.
  /// Every row opens a real existing destination: vaccination records
  /// live on each pet profile, vet visits book through Doctors,
  /// medications use the tracker, grooming opens the store category.
  Widget _howCanIHelp(BuildContext context) {
    final rows = <(String, Color, VoidCallback)>[
      (
        'Vaccinations',
        const Color(0xFFDCD1ED),
        () => Navigator.of(context).pushNamed('/pets'),
      ),
      (
        'Vet Visits',
        const Color(0xFFC8DFDC),
        () => Navigator.of(context)
            .push(VetPageRoute<void>(builder: (_) => const DoctorsScreen())),
      ),
      (
        'Medications',
        const Color(0xFFB9C6E3),
        () => Navigator.of(context).push(
          VetPageRoute<void>(builder: (_) => const MedicationTrackerScreen()),
        ),
      ),
      (
        'Grooming',
        const Color(0xFFF8E5A5),
        () =>
            Navigator.of(context)
                .push(VetPageRoute<void>(builder: (_) => const StoreScreen())),
      ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'How can I help?',
            style: TextStyle(
              color: Color(0xFF282828),
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Material(
              color: rows[i].$2,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: rows[i].$3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          rows[i].$1,
                          style: const TextStyle(
                            color: Color(0xFF282828),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFF171717),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Image-left listing card for one real pet (reference listing style).
  Widget _petListingCard(BuildContext context, Pet pet) {
    final status = pet.vaccinationRecords.isNotEmpty
        ? '${pet.vaccinationRecords.length} vaccination '
              '${pet.vaccinationRecords.length == 1 ? 'record' : 'records'}'
        : pet.vaccinationStatus.label;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () =>
            Navigator.of(context).pushNamed('/pet-profile', arguments: pet),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              PetImage(
                pet: pet,
                width: 84,
                height: 84,
                borderRadius: BorderRadius.circular(20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF282828),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${pet.species} · ${pet.breed}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF76716C),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC8DFDC),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          color: Color(0xFF282828),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF76716C)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recordsAndReminders(BuildContext context, List<Pet> pets) {
    final reminders = <_Reminder>[];
    final timeline = <_TimelineEntry>[];
    final now = DateTime.now();
    for (final pet in pets) {
      if (pet.createdAt != null) {
        timeline.add(
          _TimelineEntry(
            date: pet.createdAt!,
            icon: Icons.pets_rounded,
            title: '${pet.name} added to VetAware',
            subtitle: '${pet.species} · ${pet.breed}',
          ),
        );
      }
      for (final record in pet.vaccinationRecords) {
        if (record.date != null) {
          timeline.add(
            _TimelineEntry(
              date: record.date!,
              icon: Icons.vaccines_rounded,
              title: '${pet.name} · ${record.name}',
              subtitle: record.clinic.isEmpty
                  ? 'Vaccination recorded'
                  : 'Vaccination at ${record.clinic}',
            ),
          );
        }
        final due = record.nextDue;
        if (due != null) {
          // Date-only comparison: a vaccine due today is not overdue
          // just because its stored time is midnight.
          final days = DateTime(
            due.year,
            due.month,
            due.day,
          ).difference(DateTime(now.year, now.month, now.day)).inDays;
          if (days < 0) {
            reminders.add(
              _Reminder(
                icon: Icons.warning_amber_rounded,
                color: Color(0xFFB3261E),
                soft: Color(0xFFFBEAEA),
                title: '${pet.name} · ${record.name} overdue',
                subtitle: 'Was due ${_dateLabel(due)} — book a vet visit.',
              ),
            );
          } else if (days <= 30) {
            reminders.add(
              _Reminder(
                icon: Icons.schedule_rounded,
                color: Color(0xFF8A6D1F),
                soft: Color(0xFFF8E5A5),
                title: '${pet.name} · ${record.name} due soon',
                subtitle: days == 0
                    ? 'Due today (${_dateLabel(due)}) — book a vet visit.'
                    : days == 1
                    ? 'Due tomorrow (${_dateLabel(due)}).'
                    : 'Due ${_dateLabel(due)} (in $days days).',
              ),
            );
          }
        }
      }
      if (pet.vaccinationRecords.isEmpty &&
          pet.vaccinationStatus == VaccinationStatus.unknown) {
        reminders.add(
          _Reminder(
            icon: Icons.help_outline_rounded,
            color: Color(0xFF282828),
            soft: Color(0xFFDCD1ED),
            title: '${pet.name} · vaccination status unknown',
            subtitle: 'Add vaccination records to get due-date reminders.',
          ),
        );
      }
    }
    timeline.sort((a, b) => b.date.compareTo(a.date));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pets.isNotEmpty) ...[
          Text('Your pets', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          for (final pet in pets) ...[
            _petListingCard(context, pet),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
        ],
        Text('Reminders', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (pets.isEmpty)
          const Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(22)),
            ),
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('Add a pet to see vaccination reminders here.'),
            ),
          )
        else if (reminders.isEmpty)
          const Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(22)),
            ),
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: Color(0xFF2F6B5E)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Nothing due in the next 30 days. Nice work.'),
                  ),
                ],
              ),
            ),
          )
        else
          for (final reminder in reminders) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: reminder.soft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(reminder.icon, color: reminder.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.title,
                          style: TextStyle(
                            color: reminder.color,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reminder.subtitle,
                          style: const TextStyle(
                            color: Color(0xFF282828),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 18),
        Text('Records timeline', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (timeline.isEmpty)
          const Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(22)),
            ),
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No records yet. Vaccinations you add to a pet profile '
                'will appear here.',
              ),
            ),
          )
        else
          Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(22)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: Column(
                children: [
                  for (var i = 0; i < timeline.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Color(0xFFDCD1ED),
                        child: Icon(
                          timeline[i].icon,
                          color: Color(0xFF282828),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        timeline[i].title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(timeline[i].subtitle),
                      trailing: Text(
                        _dateLabel(timeline[i].date),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (pets.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'AI care per pet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final pet in pets)
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome_rounded, size: 17),
                  label: Text('Ask about ${pet.name}'),
                  onPressed: () => Navigator.of(context).push(
                    VetPageRoute<void>(
                      builder: (_) => AiChatScreen(
                        initialPet: pet,
                        initialPets: pets,
                        service: aiService,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static String _dateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = date.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}

class _Reminder {
  final IconData icon;
  final Color color;
  final Color soft;
  final String title;
  final String subtitle;
  const _Reminder({
    required this.icon,
    required this.color,
    required this.soft,
    required this.title,
    required this.subtitle,
  });
}

class _TimelineEntry {
  final DateTime date;
  final IconData icon;
  final String title;
  final String subtitle;
  const _TimelineEntry({
    required this.date,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}
