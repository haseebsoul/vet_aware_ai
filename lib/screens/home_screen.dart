import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/appointment.dart';
import '../models/care_reminder.dart';
import '../models/pet.dart';
import '../models/veterinarian.dart';
import '../services/appointment_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/pet_repository.dart';
import '../services/reminder_repository.dart';
import '../services/veterinarian_repository.dart';
import '../widgets/pressable_scale.dart';

/// Home-screen presentation palette. Kept local so this screen does not
/// change the appearance of other screens or shared navigation.
abstract final class _HomePalette {
  static const teal = Color(0xFF16B8A6);
  static const tealDark = Color(0xFF087B71);
  static const cloud = Color(0xFFF7FAFC);
  static const white = Color(0xFFFFFFFF);
  static const slate = Color(0xFF65758B);
  static const ink = Color(0xFF183B3A);
  static const tealWash = Color(0xFFE7F7F4);
  static const border = Color(0xFFE5ECEF);
}

const double _homeDesktopBreakpoint = 920;

class HomeScreen extends StatefulWidget {
  final VoidCallback? onViewAllPets;
  final VoidCallback? onPets;
  final VoidCallback? onFindVet;
  final VoidCallback? onAppointments;
  final VoidCallback? onReminders;
  final VoidCallback? onQuickActions;

  const HomeScreen({
    super.key,
    this.onViewAllPets,
    this.onPets,
    this.onFindVet,
    this.onAppointments,
    this.onReminders,
    this.onQuickActions,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Pet>> _petsStream;
  late final Stream<List<CareReminder>> _remindersStream;
  late final Stream<List<Appointment>> _appointmentsStream;
  late final Stream<List<Veterinarian>> _vetsStream;

  late final PageController _petsController;
  int _currentPetPage = 0;
  int _selectedPeriod = 1;

  static const List<String> _periodLabels = ['Daily', 'Weekly', 'Monthly'];

  @override
  void initState() {
    super.initState();
    // Use the application's existing repositories and authenticated-user
    // scoping. Do not query guessed top-level collections from this screen.
    _petsStream = PetRepository.instance.watchPets();
    _remindersStream = ReminderRepository.instance.watch(includeCompleted: false);
    _appointmentsStream = AppointmentRepository.instance.watchMine();
    _vetsStream = VeterinarianRepository.instance.watchDirectory();

    _petsController = PageController(viewportFraction: .84);
    _petsController.addListener(_updatePetPage);
  }

  void _updatePetPage() {
    if (!_petsController.hasClients || !_petsController.position.haveDimensions) {
      return;
    }
    final page = (_petsController.page ?? 0).round();
    if (page != _currentPetPage && mounted) {
      setState(() => _currentPetPage = page);
    }
  }

  @override
  void dispose() {
    _petsController.removeListener(_updatePetPage);
    _petsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userName = FirebaseAuthService.currentUser?.displayName?.trim();
    final greeting = _greeting();

    return Scaffold(
      backgroundColor: _HomePalette.cloud,
      body: StreamBuilder<List<Pet>>(
        stream: _petsStream,
        builder: (context, petsSnapshot) {
          final pets = petsSnapshot.data ?? const <Pet>[];
          return StreamBuilder<List<CareReminder>>(
            stream: _remindersStream,
            builder: (context, remindersSnapshot) {
              final reminders = remindersSnapshot.data ?? const <CareReminder>[];
              return StreamBuilder<List<Appointment>>(
                stream: _appointmentsStream,
                builder: (context, appointmentsSnapshot) {
                  final appointments =
                      appointmentsSnapshot.data ?? const <Appointment>[];
                  return StreamBuilder<List<Veterinarian>>(
                    stream: _vetsStream,
                    builder: (context, vetsSnapshot) {
                      final vets = vetsSnapshot.data ?? const <Veterinarian>[];
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final isDesktop =
                              constraints.maxWidth >= _homeDesktopBreakpoint;
                          final isLoading = petsSnapshot.connectionState ==
                                  ConnectionState.waiting ||
                              remindersSnapshot.connectionState ==
                                  ConnectionState.waiting ||
                              appointmentsSnapshot.connectionState ==
                                  ConnectionState.waiting ||
                              vetsSnapshot.connectionState ==
                                  ConnectionState.waiting;
                          final hasError = petsSnapshot.hasError ||
                              remindersSnapshot.hasError ||
                              appointmentsSnapshot.hasError ||
                              vetsSnapshot.hasError;

                          return SingleChildScrollView(
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: EdgeInsets.fromLTRB(
                              isDesktop ? 36 : 20,
                              18,
                              isDesktop ? 36 : 20,
                              36,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 1240),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _Reveal(
                                      delay: 0,
                                      child: _buildHeader(userName, greeting),
                                    ),
                                    const SizedBox(height: 24),
                                    _Reveal(
                                      delay: 50,
                                      child: _buildPeriodSelector(),
                                    ),
                                    const SizedBox(height: 20),
                                    if (hasError)
                                      _buildLoadNotice()
                                    else if (isLoading && pets.isEmpty)
                                      _buildLoadingState()
                                    else if (isDesktop)
                                      _buildDesktopLayout(
                                        pets,
                                        reminders,
                                        appointments,
                                        vets,
                                      )
                                    else
                                      _buildMobileLayout(
                                        pets,
                                        reminders,
                                        appointments,
                                        vets,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _buildHeader(String? userName, String greeting) {
    final safeName =
        userName == null || userName.isEmpty ? 'there' : userName;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'VETAWARE AI',
                style: TextStyle(
                  color: _HomePalette.tealDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.7,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                greeting + ', ' + safeName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _HomePalette.ink,
                  fontSize: 25,
                  height: 1.16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'A clearer view of your companions’ care.',
                style: TextStyle(
                  color: _HomePalette.slate,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _HomePalette.tealWash,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: _HomePalette.teal.withValues(alpha: .16)),
          ),
          child: const Icon(
            Icons.pets_rounded,
            color: _HomePalette.tealDark,
            size: 23,
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _HomePalette.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _HomePalette.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / _periodLabels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: _selectedPeriod * tabWidth,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: _HomePalette.tealWash,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              Row(
                children: List.generate(_periodLabels.length, (index) {
                  final selected = _selectedPeriod == index;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedPeriod = index);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              color: selected
                                  ? _HomePalette.tealDark
                                  : _HomePalette.slate,
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                            child: Text(_periodLabels[index]),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMobileLayout(
    List<Pet> pets,
    List<CareReminder> reminders,
    List<Appointment> appointments,
    List<Veterinarian> vets,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Reveal(
          delay: 80,
          child: _buildHeroCard(pets, reminders, appointments),
        ),
        const SizedBox(height: 18),
        _Reveal(
          delay: 130,
          child: _buildStatsRow(pets, reminders, appointments),
        ),
        const SizedBox(height: 28),
        _Reveal(delay: 180, child: _buildCompanionsSection(pets)),
        const SizedBox(height: 28),
        _Reveal(delay: 220, child: _buildQuickActions()),
        const SizedBox(height: 28),
        _Reveal(
          delay: 270,
          child: _buildActivitySection(reminders, appointments),
        ),
        const SizedBox(height: 28),
        _Reveal(delay: 320, child: _buildVetsSection(vets)),
      ],
    );
  }

  Widget _buildDesktopLayout(
    List<Pet> pets,
    List<CareReminder> reminders,
    List<Appointment> appointments,
    List<Veterinarian> vets,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Reveal(
                delay: 80,
                child: _buildHeroCard(pets, reminders, appointments),
              ),
              const SizedBox(height: 18),
              _Reveal(
                delay: 130,
                child: _buildStatsRow(pets, reminders, appointments),
              ),
              const SizedBox(height: 26),
              _Reveal(
                delay: 220,
                child: _buildActivitySection(reminders, appointments),
              ),
              const SizedBox(height: 26),
              _Reveal(delay: 300, child: _buildQuickActions()),
            ],
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Reveal(
                delay: 150,
                child: _buildCompanionsSection(pets),
              ),
              const SizedBox(height: 26),
              _Reveal(
                delay: 240,
                child: _buildVetsSection(vets),
              ),
            ],
          ),
        ),
      ],
    );
  }

  DateTime _periodEnd() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 0:
        return DateTime(now.year, now.month, now.day + 1);
      case 1:
        return now.add(const Duration(days: 7));
      default:
        return now.add(const Duration(days: 30));
    }
  }

  List<CareReminder> _remindersInPeriod(List<CareReminder> reminders) {
    final now = DateTime.now();
    final end = _periodEnd();
    final items = reminders
        .where((r) =>
            r.status == 'pending' &&
            !r.dueAt.isBefore(now) &&
            r.dueAt.isBefore(end))
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return items;
  }

  List<Appointment> _appointmentsInPeriod(
    List<Appointment> appointments,
  ) {
    final now = DateTime.now();
    final end = _periodEnd();
    final items = appointments
        .where((a) =>
            a.startAt.isAfter(now) &&
            a.startAt.isBefore(end) &&
            const {'requested', 'confirmed'}.contains(a.status))
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return items;
  }

  Widget _buildHeroCard(
    List<Pet> pets,
    List<CareReminder> reminders,
    List<Appointment> appointments,
  ) {
    final pending = reminders
        .where((r) => r.status == 'pending')
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final upcomingAppointments = appointments
        .where((a) =>
            a.startAt.isAfter(DateTime.now()) &&
            const {'requested', 'confirmed'}.contains(a.status))
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    final reminder = pending.isEmpty ? null : pending.first;
    final appointment =
        upcomingAppointments.isEmpty ? null : upcomingAppointments.first;
    final showReminder = reminder != null &&
        (appointment == null ||
            !reminder.dueAt.isAfter(appointment.startAt));
    final vaccinatedCount = pets.where((p) => p.isVaccinated).length;
    final coverage = pets.isEmpty ? 0.0 : vaccinatedCount / pets.length;

    String eyebrow;
    String title;
    String description;
    String dateText;
    String actionText;
    VoidCallback action;
    CareReminder? completableReminder;

    if (showReminder && reminder != null) {
      final pet = pets.where((p) => p.id == reminder.petId).firstOrNull;
      final petName = pet?.name ?? 'your pet';
      final isOverdue = reminder.dueAt.isBefore(DateTime.now());
      eyebrow = isOverdue ? 'CARE NEEDS ATTENTION' : 'UPCOMING CARE';
      title = reminder.title.isEmpty ? 'Care reminder for ' + petName : reminder.title;
      description = reminder.description.isNotEmpty
          ? reminder.description
          : 'Keep ' + petName + ' on track with their care routine.';
      dateText = isOverdue
          ? 'Overdue · ' + _formatDate(reminder.dueAt)
          : 'Due ' + _formatDate(reminder.dueAt);
      actionText = 'View reminders';
      action = widget.onReminders ??
          () => Navigator.pushNamed(context, '/reminders');
      completableReminder = reminder;
    } else if (appointment != null) {
      eyebrow = 'NEXT APPOINTMENT';
      title = appointment.clinicNameSnapshot.isNotEmpty
          ? appointment.clinicNameSnapshot
          : appointment.vetNameSnapshot.isNotEmpty
              ? appointment.vetNameSnapshot
              : 'Your upcoming visit';
      description = 'For ' +
          appointment.petNameSnapshot +
          (appointment.vetNameSnapshot.isNotEmpty
              ? ' · ' + appointment.vetNameSnapshot
              : '');
      dateText = _formatDate(appointment.startAt);
      actionText = 'View appointments';
      action = widget.onAppointments ??
          () => Navigator.pushNamed(context, '/appointments');
    } else {
      eyebrow = 'YOUR CARE OVERVIEW';
      title = pets.isEmpty ? 'Start with your first companion' : 'You’re all caught up';
      description = pets.isEmpty
          ? 'Add a pet to begin keeping their care in one place.'
          : 'No pending reminders or upcoming appointments were found.';
      dateText = pets.isEmpty
          ? 'Your pet profiles will appear here'
          : 'Your care schedule is clear';
      actionText = pets.isEmpty ? 'Add a pet' : 'Explore care tips';
      action = pets.isEmpty
          ? (widget.onPets ?? () => Navigator.pushNamed(context, '/pets'))
          : () => Navigator.pushNamed(context, '/learn');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_HomePalette.tealWash, Color(0xFFF4FBFA)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _HomePalette.teal.withValues(alpha: .15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Eyebrow(text: eyebrow),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _HomePalette.ink,
                        fontSize: 20,
                        height: 1.18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.45,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _HomePalette.slate,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          color: _HomePalette.tealDark,
                          size: 13,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            dateText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _HomePalette.tealDark,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _CoverageRing(
                value: coverage,
                label: pets.isEmpty
                    ? 'Pets'
                    : 'Vaccinated',
                valueLabel: pets.isEmpty
                    ? '—'
                    : (coverage * 100).round().toString() + '%',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  action();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _HomePalette.tealDark,
                  foregroundColor: _HomePalette.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(actionText),
                    const SizedBox(width: 7),
                    const Icon(Icons.arrow_forward_rounded, size: 16),
                  ],
                ),
              ),
              if (completableReminder?.id != null)
                TextButton(
                  onPressed: () => _completeReminder(completableReminder!),
                  style: TextButton.styleFrom(
                    foregroundColor: _HomePalette.tealDark,
                  ),
                  child: const Text('Mark complete'),
                ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            height: 1,
            color: _HomePalette.teal.withValues(alpha: .13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: _HomePalette.tealDark,
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Care information from your saved pet records',
                  style: TextStyle(
                    color: _HomePalette.slate.withValues(alpha: .9),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _completeReminder(CareReminder reminder) async {
    final id = reminder.id;
    if (id == null) return;
    try {
      await ReminderRepository.instance.setStatus(id, 'completed');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder marked as completed.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update this reminder. Please try again.'),
        ),
      );
    }
  }

  String _formatDate(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  Widget _buildStatsRow(
    List<Pet> pets,
    List<CareReminder> reminders,
    List<Appointment> appointments,
  ) {
    final dueCount = _remindersInPeriod(reminders).length;
    final visitsCount = _appointmentsInPeriod(appointments).length;

    return Row(
      children: [
        Expanded(
          child: _GlanceCard(
            icon: Icons.pets_rounded,
            label: 'Pets',
            value: pets.length.toString(),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _GlanceCard(
            icon: Icons.notifications_active_outlined,
            label: 'Due soon',
            value: dueCount.toString(),
            accent: true,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _GlanceCard(
            icon: Icons.event_available_outlined,
            label: 'Visits',
            value: visitsCount.toString(),
          ),
        ),
      ],
    );
  }

  Widget _buildCompanionsSection(List<Pet> pets) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'Your companions',
          action: 'View all',
          onAction: widget.onViewAllPets ??
              widget.onPets ??
              () => Navigator.pushNamed(context, '/pets'),
        ),
        const SizedBox(height: 12),
        if (pets.isEmpty)
          _EmptyPanel(
            icon: Icons.pets_rounded,
            title: 'Your pet profiles will live here',
            message: 'Add a companion to see their details and care status.',
            actionLabel: 'Add a pet',
            onAction: widget.onPets ??
                () => Navigator.pushNamed(context, '/pets'),
          )
        else
          Column(
            children: [
              SizedBox(
                height: 202,
                child: PageView.builder(
                  controller: _petsController,
                  itemCount: pets.length,
                  itemBuilder: (context, index) => AnimatedBuilder(
                    animation: _petsController,
                    builder: (context, child) {
                      var scale = 1.0;
                      if (_petsController.hasClients &&
                          _petsController.position.haveDimensions) {
                        final page = _petsController.page ??
                            _petsController.initialPage.toDouble();
                        scale = (1 - (page - index).abs() * .045)
                            .clamp(.95, 1.0).toDouble();
                      }
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 9),
                      child: _PetFeatureCard(pet: pets[index]),
                    ),
                  ),
                ),
              ),
              if (pets.length > 1) ...[
                const SizedBox(height: 11),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    pets.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: index == _currentPetPage ? 19 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: index == _currentPetPage
                            ? _HomePalette.teal
                            : _HomePalette.slate.withValues(alpha: .24),
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'Care shortcuts'),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = 10.0;
            final tileWidth = (constraints.maxWidth - spacing * 2) / 3;
            return Row(
              children: [
                SizedBox(
                  width: tileWidth,
                  child: _QuickAction(
                    icon: Icons.location_on_outlined,
                    title: 'Find a vet',
                    subtitle: 'Explore care',
                    onTap: widget.onFindVet ??
                        () => Navigator.pushNamed(context, '/find-vet'),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: tileWidth,
                  child: _QuickAction(
                    icon: Icons.calendar_month_outlined,
                    title: 'Appointments',
                    subtitle: 'Your visits',
                    onTap: widget.onAppointments ??
                        () => Navigator.pushNamed(context, '/appointments'),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: tileWidth,
                  child: _QuickAction(
                    icon: Icons.notifications_none_rounded,
                    title: 'Reminders',
                    subtitle: 'Care schedule',
                    onTap: widget.onReminders ??
                        () => Navigator.pushNamed(context, '/reminders'),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        PressableScale(
          onTap: widget.onQuickActions ??
              widget.onPets ??
              () => Navigator.pushNamed(context, '/pets'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            decoration: BoxDecoration(
              color: _HomePalette.tealWash,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: _HomePalette.teal.withValues(alpha: .15),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.add_circle_outline, color: _HomePalette.tealDark),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Add or manage a pet',
                    style: TextStyle(
                      color: _HomePalette.tealDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: _HomePalette.tealDark,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySection(
    List<CareReminder> reminders,
    List<Appointment> appointments,
  ) {
    final visits = _pastAppointmentCounts(appointments);
    final care = _futureReminderCounts(reminders);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          title: 'Care activity',
          subtitle: 'Based on your saved appointments and reminders',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ChartCard(
                title: 'Appointments',
                subtitle: 'Previous 6 months',
                values: visits,
                emptyText: 'No appointment history yet',
                color: _HomePalette.teal,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ChartCard(
                title: 'Upcoming care',
                subtitle: 'Next 6 months',
                values: care,
                emptyText: 'No reminders scheduled',
                color: _HomePalette.slate,
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<int> _pastAppointmentCounts(List<Appointment> appointments) {
    final now = DateTime.now();
    final counts = List<int>.filled(6, 0);
    for (final appointment in appointments) {
      if (const {'cancelled_by_owner', 'cancelled_by_vet', 'rejected'}
          .contains(appointment.status)) {
        continue;
      }
      final date = appointment.startAt;
      final monthsAgo =
          (now.year - date.year) * 12 + now.month - date.month;
      if (monthsAgo >= 0 && monthsAgo < 6 && !date.isAfter(now)) {
        counts[5 - monthsAgo]++;
      }
    }
    return counts;
  }

  List<int> _futureReminderCounts(List<CareReminder> reminders) {
    final now = DateTime.now();
    final counts = List<int>.filled(6, 0);
    for (final reminder in reminders) {
      if (reminder.status != 'pending' ||
          reminder.dueAt.isBefore(now)) {
        continue;
      }
      final monthsAhead =
          (reminder.dueAt.year - now.year) * 12 +
              reminder.dueAt.month -
              now.month;
      if (monthsAhead >= 0 && monthsAhead < 6) {
        counts[monthsAhead]++;
      }
    }
    return counts;
  }

  Widget _buildVetsSection(List<Veterinarian> vets) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'Verified veterinarians',
          action: 'See all',
          onAction: widget.onFindVet ??
              () => Navigator.pushNamed(context, '/find-vet'),
        ),
        const SizedBox(height: 12),
        if (vets.isEmpty)
          const _EmptyPanel(
            icon: Icons.medical_services_outlined,
            title: 'Directory is being updated',
            message: 'Verified providers will appear here when available.',
          )
        else
          ...vets.take(3).map(
                (vet) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _VetCard(
                    vet: vet,
                    onTap: widget.onFindVet ??
                        () => Navigator.pushNamed(context, '/find-vet'),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildLoadNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _HomePalette.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _HomePalette.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: _HomePalette.slate),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Some dashboard information could not be loaded. Other available sections are still shown.',
              style: TextStyle(
                color: _HomePalette.slate,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 70),
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: _HomePalette.teal,
        ),
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  final String text;
  const _Eyebrow({required this.text});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: _HomePalette.tealDark,
          fontSize: 9.5,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w800,
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  const _SectionHeading({
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _HomePalette.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.25,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: _HomePalette.slate,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: _HomePalette.tealDark,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              action!,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }
}

class _CoverageRing extends StatelessWidget {
  final double value;
  final String label;
  final String valueLabel;

  const _CoverageRing({
    required this.value,
    required this.label,
    required this.valueLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      child: Column(
        children: [
          SizedBox(
            width: 65,
            height: 65,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, child) =>
                      CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    backgroundColor:
                        _HomePalette.tealDark.withValues(alpha: .12),
                    valueColor: const AlwaysStoppedAnimation(
                      _HomePalette.tealDark,
                    ),
                  ),
                ),
                Text(
                  valueLabel,
                  style: const TextStyle(
                    color: _HomePalette.tealDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _HomePalette.slate,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlanceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool accent;

  const _GlanceCard({
    required this.icon,
    required this.label,
    required this.value,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 7),
      decoration: BoxDecoration(
        color: _HomePalette.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _HomePalette.border),
      ),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accent
                  ? _HomePalette.tealWash
                  : _HomePalette.cloud,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: accent ? _HomePalette.tealDark : _HomePalette.slate,
              size: 17,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(
              color: _HomePalette.ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _HomePalette.slate,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetFeatureCard extends StatelessWidget {
  final Pet pet;
  const _PetFeatureCard({required this.pet});

  @override
  Widget build(BuildContext context) {
    final image = pet.imageBytes != null
        ? Image.memory(pet.imageBytes!, fit: BoxFit.cover)
        : Image.asset(
            pet.imagePath.isEmpty
                ? 'assets/images/pet_care_hero.png'
                : pet.imagePath,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Image.asset(
              'assets/images/pet_care_hero.png',
              fit: BoxFit.cover,
            ),
          );

    return PressableScale(
      onTap: () => Navigator.pushNamed(
        context,
        '/pet-profile',
        arguments: pet,
      ),
      borderRadius: BorderRadius.circular(20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(tag: 'pet-photo-' + (pet.id ?? pet.name), child: image),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xB8173B3A),
                  ],
                  stops: [.35, 1],
                ),
              ),
            ),
            Positioned(
              left: 15,
              right: 15,
              bottom: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          pet.breed + ' · ' +
                              pet.age.toString() +
                              (pet.age == 1 ? ' yr' : ' yrs'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE7F1F0),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .94),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      pet.isVaccinated ? 'Vaccinated' : 'Needs review',
                      style: const TextStyle(
                        color: _HomePalette.tealDark,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
        decoration: BoxDecoration(
          color: _HomePalette.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _HomePalette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 31,
              height: 31,
              decoration: BoxDecoration(
                color: _HomePalette.tealWash,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _HomePalette.tealDark, size: 17),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _HomePalette.ink,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _HomePalette.slate,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VetCard extends StatelessWidget {
  final Veterinarian vet;
  final VoidCallback onTap;

  const _VetCard({required this.vet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final specialty = vet.specialties.isNotEmpty
        ? vet.specialties.first
        : 'Veterinary care';
    final location = [vet.area, vet.city]
        .where((part) => part.trim().isNotEmpty)
        .join(', ');

    return PressableScale(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _HomePalette.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: _HomePalette.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _HomePalette.tealWash,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.medical_services_outlined,
                color: _HomePalette.tealDark,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vet.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _HomePalette.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    vet.clinicName.isNotEmpty ? vet.clinicName : specialty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _HomePalette.slate,
                      fontSize: 10.5,
                    ),
                  ),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _HomePalette.slate.withValues(alpha: .75),
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: _HomePalette.slate,
              size: 13,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<int> values;
  final String emptyText;
  final Color color;

  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.values,
    required this.emptyText,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final hasValues = values.any((value) => value > 0);
    return Container(
      height: 150,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _HomePalette.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _HomePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _HomePalette.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              color: _HomePalette.slate,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: hasValues
                ? _MiniBarChart(values: values, color: color)
                : Center(
                    child: Text(
                      emptyText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _HomePalette.slate,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MiniBarChart extends StatelessWidget {
  final List<int> values;
  final Color color;

  const _MiniBarChart({required this.values, required this.color});

  @override
  Widget build(BuildContext context) {
    var maxValue = 0;
    for (final value in values) {
      if (value > maxValue) maxValue = value;
    }
    final safeMax = maxValue == 0 ? 1 : maxValue;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var index = 0; index < values.length; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  height: (values[index] / safeMax * 56).clamp(4.0, 56.0).toDouble(),
                  decoration: BoxDecoration(
                    color: index == values.length - 1
                        ? color
                        : color.withValues(alpha: .20),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _HomePalette.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _HomePalette.border),
      ),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: _HomePalette.tealWash,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _HomePalette.tealDark, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _HomePalette.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _HomePalette.slate,
              fontSize: 10.5,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _Reveal extends StatefulWidget {
  final Widget child;
  final int delay;

  const _Reveal({required this.child, this.delay = 0});

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, .035),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
