import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../models/care_reminder.dart';
import '../models/pet.dart';
import '../services/appointment_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/pet_repository.dart';
import '../services/reminder_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/pressable_scale.dart';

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
  late final PageController _petsController = PageController(
    viewportFraction: .86,
  );
  int _currentPetPage = 0;

  @override
  void initState() {
    super.initState();
    _petsController.addListener(_updatePetPage);
  }

  void _updatePetPage() {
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
    final greeting = switch (DateTime.now().hour) {
      < 12 => 'Good morning',
      < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: StreamBuilder<List<Pet>>(
        stream: PetRepository.instance.watchPets(),
        builder: (context, petSnapshot) {
          final pets = petSnapshot.data ?? const <Pet>[];
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _header(context, greeting, userName, pets),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -26),
                  child: _petCarousel(context, pets, petSnapshot),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeading('Your day at a glance'),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _countCard(
                              icon: Icons.pets_rounded,
                              label: 'Pets',
                              stream: Stream.value(pets.length),
                              tone: AppColors.teal,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: StreamBuilder<List<CareReminder>>(
                              stream: ReminderRepository.instance.watch(
                                includeCompleted: false,
                              ),
                              builder: (context, snapshot) => _countCard(
                                icon: Icons.notifications_active_outlined,
                                label: 'Due soon',
                                stream: Stream.value(
                                  snapshot.data
                                          ?.where(
                                            (r) => r.dueAt.isBefore(
                                              DateTime.now().add(
                                                const Duration(days: 7),
                                              ),
                                            ),
                                          )
                                          .length ??
                                      0,
                                ),
                                tone: AppColors.coral,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: StreamBuilder<List<Appointment>>(
                              stream: AppointmentRepository.instance
                                  .watchMine(),
                              builder: (context, snapshot) => _countCard(
                                icon: Icons.event_available_outlined,
                                label: 'Visits',
                                stream: Stream.value(
                                  snapshot.data
                                          ?.where(
                                            (a) =>
                                                a.startAt.isAfter(
                                                  DateTime.now(),
                                                ) &&
                                                {
                                                  'requested',
                                                  'confirmed',
                                                }.contains(a.status),
                                          )
                                          .length ??
                                      0,
                                ),
                                tone: AppColors.night,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _sectionHeading('Care shortcuts'),
                          TextButton(
                            onPressed:
                                widget.onQuickActions ??
                                widget.onPets ??
                                () => Navigator.pushNamed(context, '/pets'),
                            child: const Text('＋ Add pet'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth > 540;
                          final big = _bentoTile(
                            context,
                            icon: Icons.location_on_rounded,
                            title: 'Find a vet',
                            subtitle: 'Care nearby, when you need it',
                            color: AppColors.night,
                            onTap:
                                widget.onFindVet ??
                                () => Navigator.pushNamed(context, '/find-vet'),
                          );
                          final small = Column(
                            children: [
                              Expanded(
                                child: _bentoTile(
                                  context,
                                  icon: Icons.calendar_month_rounded,
                                  title: 'Appointments',
                                  subtitle: 'See your visits',
                                  color: AppColors.teal,
                                  onTap:
                                      widget.onAppointments ??
                                      () => Navigator.pushNamed(
                                        context,
                                        '/appointments',
                                      ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _bentoTile(
                                  context,
                                  icon: Icons.notifications_none_rounded,
                                  title: 'Reminders',
                                  subtitle: 'Stay on track',
                                  color: AppColors.coral,
                                  onTap:
                                      widget.onReminders ??
                                      () => Navigator.pushNamed(
                                        context,
                                        '/reminders',
                                      ),
                                ),
                              ),
                            ],
                          );
                          return SizedBox(
                            height: 248,
                            child: wide
                                ? Row(
                                    children: [
                                      Expanded(child: big),
                                      const SizedBox(width: 12),
                                      Expanded(child: small),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      Expanded(flex: 11, child: big),
                                      const SizedBox(width: 12),
                                      Expanded(flex: 10, child: small),
                                    ],
                                  ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      _careTip(context),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(
    BuildContext context,
    String greeting,
    String? userName,
    List<Pet> pets,
  ) => Container(
    padding: EdgeInsets.fromLTRB(
      24,
      MediaQuery.paddingOf(context).top + 22,
      24,
      48,
    ),
    decoration: const BoxDecoration(
      color: AppColors.night,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$greeting, ${userName == null || userName.isEmpty ? 'there' : userName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'How is your companion today?',
                    style: TextStyle(color: AppColors.onNight, fontSize: 14),
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 23,
              backgroundColor: AppColors.teal.withValues(alpha: .2),
              backgroundImage: const AssetImage(
                'assets/images/user_avatar.png',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: _headerCount(pets.length, 'Pets')),
            _headerDivider(),
            Expanded(
              child: StreamBuilder<List<CareReminder>>(
                stream: ReminderRepository.instance.watch(
                  includeCompleted: false,
                ),
                builder: (context, snapshot) => _headerCount(
                  snapshot.data
                          ?.where(
                            (r) => r.dueAt.isBefore(
                              DateTime.now().add(const Duration(days: 7)),
                            ),
                          )
                          .length ??
                      0,
                  'Due soon',
                ),
              ),
            ),
            _headerDivider(),
            Expanded(
              child: StreamBuilder<List<Appointment>>(
                stream: AppointmentRepository.instance.watchMine(),
                builder: (context, snapshot) => _headerCount(
                  snapshot.data
                          ?.where(
                            (a) =>
                                a.startAt.isAfter(DateTime.now()) &&
                                {'requested', 'confirmed'}.contains(a.status),
                          )
                          .length ??
                      0,
                  'Upcoming visits',
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _headerCount(int value, String label) => Column(
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (_, count, __) => Text(
          count.round().toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(height: 2),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.onNight, fontSize: 11),
      ),
    ],
  );
  Widget _headerDivider() => Container(
    width: 1,
    height: 32,
    color: AppColors.onNight.withValues(alpha: .25),
  );
  Widget _sectionHeading(String title) => Text(
    title,
    style: const TextStyle(
      color: AppColors.night,
      fontSize: 18,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _careTip(BuildContext context) => PressableScale(
    onTap: () => Navigator.pushNamed(context, '/learn'),
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0x2B16B8A6),
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
              child: Icon(
                Icons.lightbulb_outline_rounded,
                color: AppColors.teal,
              ),
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A little care goes a long way',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Explore practical tips in the care library',
                  style: TextStyle(color: AppColors.onNight, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: AppColors.teal),
        ],
      ),
    ),
  );

  Widget _petCarousel(
    BuildContext context,
    List<Pet> pets,
    AsyncSnapshot<List<Pet>> snapshot,
  ) {
    if (snapshot.hasError)
      return _emptyPetState('Your pet summary is temporarily unavailable.');
    if (pets.isEmpty)
      return _emptyPetState(
        snapshot.connectionState == ConnectionState.waiting
            ? 'Loading your companions…'
            : 'Add a companion to see their profile here.',
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionHeading('Your companions'),
              TextButton(
                onPressed:
                    widget.onViewAllPets ??
                    () => Navigator.pushNamed(context, '/pets'),
                child: const Text('View all'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 190,
          child: PageView.builder(
            controller: _petsController,
            itemCount: pets.length,
            itemBuilder: (context, index) => AnimatedBuilder(
              animation: _petsController,
              builder: (context, child) {
                var scale = 1.0;
                if (_petsController.position.haveDimensions) {
                  scale =
                      (1 -
                              ((_petsController.page ??
                                              _petsController.initialPage) -
                                          index)
                                      .abs() *
                                  .06)
                          .clamp(.94, 1);
                }
                return Transform.scale(scale: scale, child: child);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _petCard(context, pets[index]),
              ),
            ),
          ),
        ),
        if (pets.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pets.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _currentPetPage
                          ? AppColors.coral
                          : AppColors.coral.withValues(alpha: .28),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _emptyPetState(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
    child: Container(
      height: 160,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted),
      ),
    ),
  );

  Widget _petCard(BuildContext context, Pet pet) => PressableScale(
    onTap: () => Navigator.pushNamed(context, '/pet-profile', arguments: pet),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Hero(
            tag: 'pet-photo-${pet.id}',
            child: pet.imageBytes != null
                ? Image.memory(pet.imageBytes!, fit: BoxFit.cover)
                : Image.asset(
                    pet.imagePath.isEmpty
                        ? 'assets/images/pet_care_hero.png'
                        : pet.imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      'assets/images/pet_care_hero.png',
                      fit: BoxFit.cover,
                    ),
                  ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC0E1B3D)],
                stops: [.38, 1],
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pet.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${pet.breed} · ${pet.age} ${pet.age == 1 ? 'yr' : 'yrs'}',
                        style: const TextStyle(
                          color: AppColors.onNight,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    pet.isVaccinated ? 'Vaccinated' : 'Care needed',
                    style: const TextStyle(
                      color: AppColors.night,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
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

  Widget _countCard({
    required IconData icon,
    required String label,
    required Stream<int> stream,
    required Color tone,
  }) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Icon(icon, color: tone, size: 20),
        const SizedBox(height: 7),
        StreamBuilder<int>(
          stream: stream,
          builder: (context, snapshot) => Text(
            '${snapshot.data ?? 0}',
            style: const TextStyle(
              color: AppColors.night,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _bentoTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) => PressableScale(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(
            icon,
            color: color == AppColors.night ? AppColors.teal : AppColors.night,
            size: 24,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: color == AppColors.night
                      ? Colors.white
                      : AppColors.night,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                style: TextStyle(
                  color: color == AppColors.night
                      ? AppColors.onNight
                      : AppColors.night.withValues(alpha: .72),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
