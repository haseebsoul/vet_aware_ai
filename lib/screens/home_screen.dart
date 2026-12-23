import 'package:material_ui/material_ui.dart';

import '../design_system/design_system.dart';
import '../data/doctor_directory.dart';
import 'notifications_screen.dart';
import '../data/learn_articles.dart';
import '../models/pet.dart';
import '../services/firebase_auth_service.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/pet_actions.dart';
import '../widgets/pet_card.dart';
import '../widgets/pet_image.dart';
import '../widgets/vetaware_brand_mark.dart';
import 'doctors_screen.dart';
import 'pet_care_awareness_screen.dart';

/// Editorial home: masthead greeting, a dominant photographic hero, a
/// horizontal rail of tall portrait pet cards, a burgundy "today's care"
/// panel carrying the stats inline, then doctors and a Learn teaser.
/// Data-driven throughout — greeting from the signed-in user, pets and
/// stats from the repository stream. No hardcoded pets or claims.
class HomeScreen extends StatelessWidget {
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

  Future<void> _toggleFavourite(BuildContext context, Pet pet) async {
    try {
      await PetRepository.instance.setFavourite(pet, !pet.isFavourite);
    } catch (e) {
      if (context.mounted) showSnack(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = (displayName ?? FirebaseAuthService.firstName).trim();
    final greeting = Validators.greetingForHour((now ?? DateTime.now()).hour);
    return SafeArea(
      child: StreamBuilder<List<Pet>>(
        stream: petsStream ?? PetRepository.instance.watchPets(),
        builder: (context, snapshot) {
          final pets = snapshot.data ?? const <Pet>[];
          final vaccinated = pets.where((p) => p.isVaccinated).length;
          final favourites = pets.where((p) => p.isFavourite).length;
          final metadata = !snapshot.hasData || pets.isEmpty
              ? 'Your pets at a glance'
              : '${pets.length} ${pets.length == 1 ? 'pet' : 'pets'} · '
                    '$vaccinated vaccinated'
                    '${favourites > 0 ? ' · $favourites favourite${favourites == 1 ? '' : 's'}' : ''}';
          return SingleChildScrollView(
            // Rails bleed to the screen edge; padded sections pad
            // themselves. Bottom padding clears the floating nav.
            padding: const EdgeInsets.only(top: 14, bottom: 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Masthead(
                  greeting: greeting,
                  name: name,
                  metadata: metadata,
                  onProfile: () => Navigator.of(context).pushNamed('/profile'),
                ),
                const SizedBox(height: 26),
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
                      onAction: () => onSelectTab?.call(1),
                    ),
                  )
                else
                  _content(context, pets),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, List<Pet> pets) {
    final vaccinated = pets.where((p) => p.isVaccinated).length;
    final favourites = pets.where((p) => p.isFavourite).length;
    final now = this.now ?? DateTime.now();
    final dueSoon = pets.where((p) {
      final due = p.nextVaccinationDue;
      return due != null && due.isBefore(now.add(const Duration(days: 30)));
    }).length;
    final tip = learnArticles[now.day % learnArticles.length];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScrollReveal(child: _Hero(onHealthCheck: () => onSelectTab?.call(3))),
        const SizedBox(height: 34),
        _SectionHeading(
          eyebrow: 'Your companions',
          title: 'Your pets',
          actionLabel: pets.isEmpty ? null : 'See all',
          onAction: () => onSelectTab?.call(1),
        ),
        const SizedBox(height: 16),
        if (pets.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
            ),
            child: StateMessage(
              icon: Icons.pets_rounded,
              title: 'No pets yet',
              message: 'Add your first pet to start their care profile.',
              actionLabel: 'Add a pet',
              onAction: () => openPetForm(context, saver: saver),
            ),
          )
        else
          _PetRail(
            pets: pets,
            onOpen: (pet, i) => openPetDetail(
              context,
              pet,
              allPets: pets,
              heroTag: '${pet.heroTag}-home-$i',
            ),
            onToggleFavourite: (pet) => _toggleFavourite(context, pet),
            onAdd: () => openPetForm(context, saver: saver),
          ),
        const SizedBox(height: 34),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
          ),
          child: ScrollReveal(
            index: 2,
            child: _TodaysCarePanel(
              petCount: pets.length,
              vaccinated: vaccinated,
              favourites: favourites,
              dueSoon: dueSoon,
              onHealthCheck: () => onSelectTab?.call(3),
              onAddPet: () => openPetForm(context, saver: saver),
            ),
          ),
        ),
        const SizedBox(height: 34),
        _SectionHeading(
          eyebrow: 'Find care',
          title: 'Doctors & vets',
          actionLabel: 'See all',
          onAction: () => Navigator.of(context)
              .push(VetPageRoute<void>(builder: (_) => const DoctorsScreen())),
        ),
        const SizedBox(height: 16),
        SizedBox(
          // Tall enough for the directory card (illustrative-avatar
          // + not-yet-on-VetAware chips) at large text scales.
          height: 232,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
            ),
            itemCount: doctorDirectory.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) => AnimatedReveal(
              index: i,
              offsetY: 0,
              offsetX: 24,
              child: SizedBox(
                width: 300,
                child: DirectoryDoctorCard(doctor: doctorDirectory[i]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 34),
        _SectionHeading(
          eyebrow: 'Learn',
          title: 'Care, explained',
          actionLabel: 'More in Discover',
          onAction: () => onSelectTab?.call(2),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
          ),
          child: ScrollReveal(
            index: 3,
            child: _LearnTeaser(
              article: tip,
              onTap: () => Navigator.of(context).push(
                VetPageRoute<void>(
                  builder: (_) => ArticleDetailScreen(article: tip),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Eyebrow + oversized two-line greeting with the name set in burgundy.
class _Masthead extends StatelessWidget {
  final String greeting;
  final String name;
  final String metadata;
  final VoidCallback onProfile;
  const _Masthead({
    required this.greeting,
    required this.name,
    required this.metadata,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final headline = TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w800,
      height: 1.04,
      letterSpacing: -1,
      color: context.palette.ink,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const VetAwareBrandMark(size: 38),
              const SizedBox(width: 10),
              Text(
                'VETAWARE AI',
                style: TextStyle(
                  color: context.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.2,
                ),
              ),
              const Spacer(),
              const NotificationBellButton(),
              const SizedBox(width: 4),
              ProfileAvatarButton(displayName: name, onTap: onProfile),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            name.isEmpty ? '$greeting.' : '$greeting,',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: headline,
          ),
          if (name.isNotEmpty)
            Text(
              '$name.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: headline.copyWith(color: context.accent),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.pets_rounded, size: 16, color: context.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  metadata,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.palette.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dominant full-width photographic hero with an overlay headline and a
/// burgundy pill call to action.
class _Hero extends StatelessWidget {
  final VoidCallback onHealthCheck;
  const _Hero({required this.onHealthCheck});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: AppTheme.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Image.asset(
              'assets/images/tip_exercise.jpg',
              width: double.infinity,
              height: 368,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 368,
                color: context.accentSoft,
                alignment: Alignment.center,
                child: Icon(
                  Icons.pets_rounded,
                  size: 64,
                  color: context.accentDeep,
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.02),
                      Colors.black.withValues(alpha: 0.66),
                    ],
                    stops: const [0.38, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 18,
              left: 18,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                ),
                child: Text(
                  'DAILY CARE',
                  style: TextStyle(
                    color: context.accentDeep,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Care for\nevery pet.',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      letterSpacing: -0.8,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Health checks, vaccines and daily care in one place.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: onHealthCheck,
                    icon: const Icon(Icons.medical_services_rounded, size: 18),
                    label: const Text('Start health check'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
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

/// Eyebrow + bold section title with a burgundy action link.
class _SectionHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: context.palette.ink,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: context.accent,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      actionLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 17),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Horizontal rail of tall portrait pet cards, ending in an "add a pet"
/// tile so adding is reachable without leaving Home.
class _PetRail extends StatelessWidget {
  final List<Pet> pets;
  final void Function(Pet pet, int index) onOpen;
  final ValueChanged<Pet> onToggleFavourite;
  final VoidCallback onAdd;
  const _PetRail({
    required this.pets,
    required this.onOpen,
    required this.onToggleFavourite,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    // Card: 176 wide, photo 176/0.78 ≈ 226 tall, plus name/breed/meta.
    // The text block scales with the user's text size, so the rail
    // height must too (312 at 1.0x, ~331 at 1.3x) or the card overflows.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return SizedBox(
      height: 250 + 62 * textScale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
        itemCount: pets.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          if (i == pets.length) return _AddPetTile(onTap: onAdd);
          final pet = pets[i];
          return SizedBox(
            width: 176,
            child: PetCard(
              pet: pet,
              heroTag: '${pet.heroTag}-home-$i',
              onTap: () => onOpen(pet, i),
              onToggleFavourite: () => onToggleFavourite(pet),
            ),
          );
        },
      ),
    );
  }
}

class _AddPetTile extends StatelessWidget {
  final VoidCallback onTap;
  const _AddPetTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Container(
          decoration: BoxDecoration(
            color: context.accentSoft,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: context.accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.add_rounded, size: 26, color: context.accent),
              ),
              const SizedBox(height: 12),
              Text(
                'Add a pet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 3),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Start a new care profile',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.palette.muted,
                    fontSize: 12.5,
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

/// Burgundy panel carrying the day's care summary and the stats inline
/// (replaces the old stat-tile grid and quick-action row).
class _TodaysCarePanel extends StatelessWidget {
  final int petCount;
  final int vaccinated;
  final int favourites;
  final int dueSoon;
  final VoidCallback onHealthCheck;
  final VoidCallback onAddPet;
  const _TodaysCarePanel({
    required this.petCount,
    required this.vaccinated,
    required this.favourites,
    required this.dueSoon,
    required this.onHealthCheck,
    required this.onAddPet,
  });

  @override
  Widget build(BuildContext context) {
    final headline = dueSoon > 0
        ? '$dueSoon vaccination${dueSoon == 1 ? '' : 's'} due soon'
        : petCount == 0
        ? 'Start their care story'
        : 'All caught up today';
    final sub = dueSoon > 0
        ? 'Due within the next 30 days. Book a vet visit and keep the '
              'record updated here.'
        : petCount == 0
        ? 'Add your first pet, then track vaccines and health checks '
              'from one place.'
        : 'Nothing due in the next 30 days. A quick health check keeps '
              'it that way.';
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.accent, context.accentDeep],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "TODAY'S CARE",
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            headline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              height: 1.12,
              letterSpacing: -0.6,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            sub,
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _PanelStat(value: '$petCount', label: 'Pets'),
              const _PanelDivider(),
              _PanelStat(value: '$vaccinated', label: 'Vaccinated'),
              const _PanelDivider(),
              _PanelStat(value: '$favourites', label: 'Favourites'),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onHealthCheck,
                  icon: const Icon(Icons.medical_services_rounded, size: 18),
                  label: const Text(
                    'Health check',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: context.accentDeep,
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAddPet,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Add a pet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.55),
                      width: 1.4,
                    ),
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelStat extends StatelessWidget {
  final String value;
  final String label;
  const _PanelStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelDivider extends StatelessWidget {
  const _PanelDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 44,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: Colors.white.withValues(alpha: 0.28),
    );
  }
}

/// Editorial Learn teaser: full-bleed article photo with the category,
/// headline and read time overlaid.
class _LearnTeaser extends StatelessWidget {
  final LearnArticle article;
  final VoidCallback onTap;
  const _LearnTeaser({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Image.asset(
              article.imagePath,
              width: double.infinity,
              height: 272,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 272,
                color: context.accentSoft,
                alignment: Alignment.center,
                child: Icon(
                  Icons.menu_book_rounded,
                  size: 52,
                  color: context.accentDeep,
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.02),
                      Colors.black.withValues(alpha: 0.7),
                    ],
                    stops: const [0.35, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.accent,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                    child: Text(
                      article.category.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -0.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'Read article',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${article.readMinutes} min read',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
    );
  }
}
