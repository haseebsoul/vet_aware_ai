import 'package:material_ui/material_ui.dart';

import '../data/doctor_directory.dart';
import '../data/learn_articles.dart';
import '../design_system/design_system.dart';
import '../models/pet.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/logout_button.dart';
import '../widgets/pet_actions.dart';
import '../widgets/pet_image.dart';
import '../widgets/statistics_panel.dart';
import '../widgets/vetaware_brand_mark.dart';
import '../widgets/image_gallery.dart';
import 'doctors_screen.dart';
import 'notifications_screen.dart';
import 'pet_care_awareness_screen.dart';

/// Owner home in the pastel reference composition — the same layout the
/// doctor home uses: white circle actions, italic welcome, a black
/// "Add New" pill leading the pet carousel, a mint health overview,
/// pastel two-column quick actions, category rows, then doctors and a
/// Learn card, all over the floating black-disc nav.
///
/// Every number is derived from the live pet stream (counts, vaccinated
/// ratio, vaccinations due in the selected window). No invented health
/// score: when nothing is recorded the card says so.
class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onSelectTab;
  final Stream<List<Pet>>? petsStream;
  final String? displayName;
  final PetSaver? saver;

  /// Injectable clock for deterministic tests/goldens.
  final DateTime? now;
  const HomeScreen({
    super.key,
    this.onSelectTab,
    this.petsStream,
    this.displayName,
    this.saver,
    this.now,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Selected pet in the carousel (by id when present, else index).
  String? _selectedKey;

  /// Due-window selector: 0 Day, 1 Week, 2 Month.
  int _range = 1;
  static const _rangeDays = [1, 7, 30];
  static const _rangeLabels = ['Day', 'Week', 'Month'];

  String _keyFor(Pet pet, int index) => pet.id ?? 'index-$index';

  @override
  void initState() {
    super.initState();
    LocalStore.ensureLoaded();
  }

  Future<void> _toggleFavourite(Pet pet) async {
    try {
      await PetRepository.instance.setFavourite(pet, !pet.isFavourite);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.displayName ?? FirebaseAuthService.firstName).trim();
    final greeting = Validators.greetingForHour(
      (widget.now ?? DateTime.now()).hour,
    );
    return ColoredBox(
      color: context.palette.pastelBackground,
      child: SafeArea(
        child: StreamBuilder<List<Pet>>(
          stream: widget.petsStream ?? PetRepository.instance.watchPets(),
          builder: (context, snapshot) {
            final pets = snapshot.data ?? const <Pet>[];
            final vaccinated = pets.where((p) => p.isVaccinated).length;
            final metadata = !snapshot.hasData || pets.isEmpty
                ? 'Your pets at a glance'
                : '${pets.length} ${pets.length == 1 ? 'pet' : 'pets'} · '
                      '$vaccinated vaccinated';
            return SingleChildScrollView(
              // Bottom padding clears the floating nav.
              padding: const EdgeInsets.only(top: 14, bottom: 120),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(name, '$greeting · $metadata'),
                      const SizedBox(height: 22),
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData)
                        const SkeletonList(count: 2)
                      else if (snapshot.hasError)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.screenPadding,
                          ),
                          child: StateMessage(
                            icon: Icons.cloud_off_rounded,
                            title: 'Could not load your pets',
                            message: snapshot.error.toString(),
                            actionLabel: 'View My Pets',
                            onAction: () => widget.onSelectTab?.call(1),
                          ),
                        )
                      else
                        _content(pets),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(String name, String metadata) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: VetAwareLogoLockup(size: 40),
                  ),
                ),
              ),
              const Spacer(),
              const LogoutCircleButton(),
              const SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFC8DFDC),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF713C4D), width: 2),
                ),
                child: const NotificationBellButton(),
              ),
              const SizedBox(width: 8),
              ProfileAvatarButton(
                displayName: name,
                onTap: () => Navigator.of(context).pushNamed('/profile'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          ItalicWelcome(greeting: 'Welcome back!', name: name),
          const SizedBox(height: 8),
          Text(
            metadata,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.palette.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(List<Pet> pets) {
    final p = context.palette;
    final now = widget.now ?? DateTime.now();
    final vaccinated = pets.where((pet) => pet.isVaccinated).length;
    final favourites = pets.where((pet) => pet.isFavourite).length;
    final windowDays = _rangeDays[_range];
    final dueSoon = pets.where((pet) {
      final due = pet.nextVaccinationDue;
      return due != null && due.isBefore(now.add(Duration(days: windowDays)));
    }).length;
    var selectedIndex = -1;
    for (var i = 0; i < pets.length; i++) {
      if (_keyFor(pets[i], i) == _selectedKey) selectedIndex = i;
    }
    final selected = pets.isEmpty
        ? null
        : pets[selectedIndex < 0 ? 0 : selectedIndex];
    final tip = learnArticles[now.day % learnArticles.length];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 0),
              const PastelSectionTitle(title: 'Statistic'),
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: LocalStore.version,
                builder: (context, _, _) => StatisticsPanel(
                  activityLabel: 'Pet care activity',
                  categoryTitle: "Today's Health by Category",
                  nowOverride: widget.now,
                  categories: const [
                    StatisticCategory('Vaccinations', StatisticsPanel.lavender),
                    StatisticCategory('Appointments', StatisticsPanel.mint),
                    StatisticCategory('Vaccination due', StatisticsPanel.blue),
                    StatisticCategory('Pets added', StatisticsPanel.yellow),
                  ],
                  events: [
                    for (final pet in pets) ...[
                      if (pet.createdAt != null)
                        StatisticEvent(pet.createdAt!, 'Pets added'),
                      for (final r in pet.vaccinationRecords) ...[
                        if (r.date != null)
                          StatisticEvent(r.date!, 'Vaccinations'),
                        if (r.nextDue != null)
                          StatisticEvent(r.nextDue!, 'Vaccination due'),
                      ],
                    ],
                    for (final a in LocalStore.localAppointments)
                      if (DateTime.tryParse('${a['dateIso'] ?? ''}') != null)
                        StatisticEvent(
                          DateTime.parse('${a['dateIso']}'),
                          'Appointments',
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _petCarousel(pets, selected),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PastelSectionTitle(title: 'Pet Health Overview'),
              const SizedBox(height: 12),
              if (pets.isEmpty) ...[
                StateMessage(
                  icon: Icons.pets_rounded,
                  title: 'No pets yet',
                  message: 'Add your first pet to start their care profile.',
                  actionLabel: 'Add a pet',
                  onAction: () => openPetForm(context, saver: widget.saver),
                ),
                const SizedBox(height: 14),
              ],
              WellnessOverviewCard(
                title: selected == null
                    ? 'Health status'
                    : '${selected.name} · ${selected.vaccinationStatus.label}',
                headline: pets.isEmpty
                    ? 'No health overview yet'
                    : '${(vaccinated / pets.length * 100).round()}% vaccinated',
                detail: _overviewDetail(selected, dueSoon, windowDays),
                stats: [
                  WellnessStat(
                    icon: Icons.pets_rounded,
                    value: '${pets.length}',
                    label: pets.length == 1 ? 'Pet' : 'Pets',
                  ),
                  WellnessStat(
                    icon: Icons.vaccines_rounded,
                    value: '$vaccinated',
                    label: 'Vaccinated',
                  ),
                  WellnessStat(
                    icon: Icons.event_rounded,
                    value: '$dueSoon',
                    label: 'Due · ${windowDays}d',
                  ),
                ],
                progress: pets.isEmpty ? null : vaccinated / pets.length,
                progressLabel: pets.isEmpty
                    ? null
                    : '$vaccinated of ${pets.length} '
                          '${pets.length == 1 ? 'pet' : 'pets'} vaccinated'
                          '${favourites > 0 ? ' · $favourites favourite${favourites == 1 ? '' : 's'}' : ''}',
                trailing: selected == null ? null : _favouriteButton(selected),
                onTap: selected == null
                    ? null
                    : () => openPetDetail(
                        context,
                        selected,
                        allPets: pets,
                        heroTag: '${selected.heroTag}-home',
                      ),
              ),
              const SizedBox(height: 14),
              SegmentedTimeSelector(
                labels: _rangeLabels,
                selectedIndex: _range,
                onSelected: (i) => setState(() => _range = i),
              ),
              const SizedBox(height: 26),
              const PastelSectionTitle(title: 'Quick actions'),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: PastelActionCard(
                        title: 'Health check',
                        subtitle: 'Check symptoms step by step',
                        icon: Icons.medical_services_rounded,
                        color: p.pastelLavender,
                        onTap: () => widget.onSelectTab?.call(3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PastelActionCard(
                        title: 'Find a doctor',
                        subtitle: 'Doctors & vets near you',
                        icon: Icons.local_hospital_rounded,
                        color: p.pastelYellow,
                        onTap: () => Navigator.of(context).push(
                          VetPageRoute<void>(
                            builder: (_) => const DoctorsScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: PastelActionCard(
                        title: 'My pets',
                        subtitle: pets.isEmpty
                            ? 'No pets added yet'
                            : '${pets.length} ${pets.length == 1 ? 'pet' : 'pets'} in your care',
                        icon: Icons.pets_rounded,
                        color: p.pastelBlue,
                        onTap: () => widget.onSelectTab?.call(1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PastelActionCard(
                        title: 'Discover',
                        subtitle: 'Care articles & store',
                        icon: Icons.explore_rounded,
                        color: p.pastelMint,
                        onTap: () => widget.onSelectTab?.call(2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const PastelSectionTitle(title: 'Pet gallery'),
              const SizedBox(height: 12),
              const ImageGallery(initialCount: 6),
              const SizedBox(height: 26),
              const PastelSectionTitle(title: 'How can I help?'),
              const SizedBox(height: 12),
              HealthCategoryRow(
                title: 'Vaccinations',
                subtitle: dueSoon > 0
                    ? '$dueSoon due in the next $windowDays '
                          '${windowDays == 1 ? 'day' : 'days'}'
                    : 'Nothing due in the next $windowDays '
                          '${windowDays == 1 ? 'day' : 'days'}',
                icon: Icons.vaccines_rounded,
                color: p.pastelLavender,
                onTap: () => widget.onSelectTab?.call(1),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Vet visits',
                subtitle: 'Browse doctors & vets',
                icon: Icons.local_hospital_rounded,
                color: p.pastelMint,
                onTap: () => Navigator.of(context).push(
                  VetPageRoute<void>(builder: (_) => const DoctorsScreen()),
                ),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Health check',
                subtitle: 'Start a guided symptom check',
                icon: Icons.monitor_heart_rounded,
                color: p.pastelBlue,
                onTap: () => widget.onSelectTab?.call(3),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Care articles',
                subtitle: tip.title,
                icon: Icons.menu_book_rounded,
                color: p.pastelYellow,
                onTap: () => Navigator.of(context).push(
                  VetPageRoute<void>(
                    builder: (_) => ArticleDetailScreen(article: tip),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              PastelSectionTitle(
                title: 'Doctors & vets',
                actionLabel: 'See all',
                onAction: () => Navigator.of(context).push(
                  VetPageRoute<void>(builder: (_) => const DoctorsScreen()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 232,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
            ),
            itemCount: doctorDirectory.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) => SizedBox(
              width: 300,
              child: DirectoryDoctorCard(doctor: doctorDirectory[i]),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PastelSectionTitle(
                title: 'Care, explained',
                actionLabel: 'More in Discover',
                onAction: () => widget.onSelectTab?.call(2),
              ),
              const SizedBox(height: 12),
              _learnCard(tip),
            ],
          ),
        ),
      ],
    );
  }

  String _overviewDetail(Pet? selected, int dueSoon, int windowDays) {
    if (selected == null) {
      return 'Add a pet and record vaccinations to see a real overview here.';
    }
    final due = selected.nextVaccinationDue;
    final dueText = due == null
        ? 'No vaccination due date recorded for ${selected.name}.'
        : 'Next vaccination due '
              '${due.year}-${due.month.toString().padLeft(2, '0')}-'
              '${due.day.toString().padLeft(2, '0')} for ${selected.name}.';
    final windowText = dueSoon > 0
        ? ' $dueSoon due within $windowDays ${windowDays == 1 ? 'day' : 'days'}.'
        : '';
    return '$dueText$windowText Tap to open the full profile.';
  }

  Widget _favouriteButton(Pet pet) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: pet.isFavourite
          ? 'Remove ${pet.name} from favourites'
          : 'Add ${pet.name} to favourites',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _toggleFavourite(pet),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.65),
            shape: BoxShape.circle,
          ),
          child: Icon(
            pet.isFavourite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            size: 18,
            color: pet.isFavourite ? p.danger : p.ink,
          ),
        ),
      ),
    );
  }

  /// Black "Add New" pill leading a horizontal carousel of pet chips
  /// (circular photo + name), exactly as the reference.
  Widget _petCarousel(List<Pet> pets, Pet? selected) {
    final p = context.palette;
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
        itemCount: pets.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return BlackPillButton(
              label: 'Add New',
              icon: Icons.add_rounded,
              onTap: () => openPetForm(context, saver: widget.saver),
            );
          }
          final pet = pets[i - 1];
          final isSelected = identical(pet, selected);
          return Semantics(
            button: true,
            selected: isSelected,
            label: 'Select ${pet.name}',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              onTap: () => setState(() => _selectedKey = _keyFor(pet, i - 1)),
              onDoubleTap: () => openPetDetail(
                context,
                pet,
                allPets: pets,
                heroTag: '${pet.heroTag}-home-${i - 1}',
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                decoration: BoxDecoration(
                  color: isSelected ? p.pastelLavender : p.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  border: Border.all(
                    color: isSelected
                        ? p.charcoal.withValues(alpha: 0.35)
                        : p.border.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PetImage(
                      pet: pet,
                      width: 40,
                      height: 40,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    const SizedBox(width: 9),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: Text(
                        pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _learnCard(LearnArticle article) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: article.title,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        onTap: () => Navigator.of(context).push(
          VetPageRoute<void>(
            builder: (_) => ArticleDetailScreen(article: article),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: p.border.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  article.imagePath,
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 84,
                    height: 84,
                    color: p.pastelYellow,
                    alignment: Alignment.center,
                    child: Icon(Icons.menu_book_rounded, color: p.ink),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.category.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${article.readMinutes} min read · Read article',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.charcoal,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 17,
                  color: p.onCharcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
