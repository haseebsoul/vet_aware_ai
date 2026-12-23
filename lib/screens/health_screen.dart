import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';
import '../services/ai_provider.dart';
import '../services/health_check_service.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import 'ai_chat_screen.dart';
import 'check_screen.dart';
import 'messages_screen.dart';
import 'notifications_screen.dart';
import 'shared_reports_screen.dart';
import '../design_system/motion.dart';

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
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Health'),
        actions: [
          IconButton(
            tooltip: 'Shared reports',
            icon: const Icon(Icons.description_rounded),
            onPressed: () => Navigator.of(context).push(
              VetPageRoute<void>(builder: (_) => const SharedReportsScreen()),
            ),
          ),
          const NotificationBellButton(),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            8,
            AppTheme.screenPadding,
            110,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Your pet\'s\nhealth hub',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'AI care, guided checks, records and reminders in one place.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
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
                            backgroundColor: AppTheme.background,
                            appBar: AppBar(title: const Text('Health check')),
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

  Widget _aiCareCard(BuildContext context, AiService service) {
    return PressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(builder: (_) => AiChatScreen(service: service)),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primary, AppTheme.primaryDark],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: AppTheme.cardShadow,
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
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: context.accentDeep),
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
                color: AppTheme.danger,
                soft: AppTheme.dangerSoft,
                title: '${pet.name} · ${record.name} overdue',
                subtitle: 'Was due ${_dateLabel(due)} — book a vet visit.',
              ),
            );
          } else if (days <= 30) {
            reminders.add(
              _Reminder(
                icon: Icons.schedule_rounded,
                color: AppTheme.warning,
                soft: AppTheme.warningSoft,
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
            color: context.accentDeep,
            soft: context.accentSoft,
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
        Text('Reminders', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (pets.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('Add a pet to see vaccination reminders here.'),
            ),
          )
        else if (reminders.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppTheme.success),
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
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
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
                            color: AppTheme.ink,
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: Column(
                children: [
                  for (var i = 0; i < timeline.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: context.accentSoft,
                        child: Icon(
                          timeline[i].icon,
                          color: context.accentDeep,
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
