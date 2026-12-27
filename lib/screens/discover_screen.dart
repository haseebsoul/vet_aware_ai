import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_catalog.dart';
import '../services/catalog_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../services/pet_repository.dart';
import '../design_system/motion.dart';
import '../widgets/image_gallery.dart';

/// Discover — personalised adoption listings (Firestore
/// `adoptionListings` when seeded, otherwise the bundled catalog;
/// availability is confirmed after an inquiry).
///
/// Personalisation: favourites first, then species matching the signed-in
/// user's own pets (or their favourited species when signed out).
/// Pagination: 20 per page, more load on scroll. Pull-to-refresh re-ranks
/// with a new shuffle seed. Favourites persist in SharedPreferences.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  static const int pageSize = 20;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  String _species = 'All';
  String _query = '';
  bool _favouritesOnly = false;
  int _visible = DiscoverScreen.pageSize;
  int _seed = 1;
  Set<String> _preferredSpecies = {};
  bool _loadingPrefs = true;
  List<DemoPet> _listings = demoAdoptionPets;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _init();
  }

  Future<void> _init() async {
    await LocalStore.ensureLoaded();
    _listings = await CatalogRepository.loadAdoptionListings();
    // Personalise from the user's own pets when signed in.
    if (FirebaseAuthService.isSignedIn) {
      try {
        final pets = await PetRepository.instance.getPetsOnce();
        _preferredSpecies = pets.map((p) => p.species).toSet();
      } catch (_) {
        _preferredSpecies = {};
      }
    }
    if (_preferredSpecies.isEmpty) {
      final byId = {for (final p in _listings) p.id: p};
      _preferredSpecies = LocalStore.discoverFavourites
          .map((id) => byId[id])
          .whereType<DemoPet>()
          .map((p) => p.species)
          .toSet();
    }
    if (mounted) setState(() => _loadingPrefs = false);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      final total = _filtered.length;
      if (_visible < total) {
        setState(
          () => _visible = (_visible + DiscoverScreen.pageSize).clamp(0, total),
        );
      }
    }
  }

  List<DemoPet> get _filtered {
    final q = _query.trim().toLowerCase();
    final base = _listings.where((p) {
      if (_species != 'All' && p.species != _species) return false;
      if (_favouritesOnly && !LocalStore.discoverFavourites.contains(p.id)) {
        return false;
      }
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.breed.toLowerCase().contains(q) ||
          p.species.toLowerCase().contains(q) ||
          p.city.toLowerCase().contains(q) ||
          p.traits.any((t) => t.toLowerCase().contains(q));
    }).toList();
    return rankDemoPets(
      base,
      favouriteIds: LocalStore.discoverFavourites,
      preferredSpecies: _preferredSpecies,
      seed: _seed,
    );
  }

  Future<void> _refresh() async {
    _listings = await CatalogRepository.loadAdoptionListings();
    if (!mounted) return;
    setState(() {
      _seed++;
      _visible = DiscoverScreen.pageSize;
    });
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  void _resetPaging() => _visible = DiscoverScreen.pageSize;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: const Text('Discover'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Search everything',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.of(context).pushNamed('/search'),
          ),
          IconButton(
            tooltip: _favouritesOnly ? 'Show all' : 'Favourites only',
            icon: Icon(
              _favouritesOnly
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: Color(0xFF171717),
            ),
            onPressed: () => setState(() {
              _favouritesOnly = !_favouritesOnly;
              _resetPaging();
            }),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            final all = _filtered;
            final shown = all.take(_visible).toList();
            return RefreshIndicator(
              color: Color(0xFF171717),
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    sliver: SliverList.list(
                      children: [
                        const Text(
                          'Find your new best friend',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF282828),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _preferredSpecies.isEmpty
                              ? 'Adoption listings ranked for you. Pull to refresh for a new mix.'
                              : 'Ranked for you — ${[..._preferredSpecies].join(' & ')} pets and your favourites come first.',
                          style: const TextStyle(color: Color(0xFF76716C)),
                        ),
                        const SizedBox(height: 14),
                        // Explore entry points: Store / Doctors / Cart.
                        Row(
                          children: [
                            for (final link in const [
                              (Icons.storefront_rounded, 'Store', '/store'),
                              (
                                Icons.medical_services_rounded,
                                'Doctors',
                                '/doctors',
                              ),
                              (Icons.shopping_cart_rounded, 'Cart', '/cart'),
                            ]) ...[
                              Expanded(
                                child: PressScale(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    icon: Icon(link.$1, size: 18),
                                    label: Text(
                                      link.$2,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(context)
                                            .pushNamed(link.$3),
                                  ),
                                ),
                              ),
                              if (link.$2 != 'Cart') const SizedBox(width: 8),
                            ],
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Pet gallery',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF282828),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Scroll photos by category — dogs, cats, grooming, vaccination and clinic care.',
                          style: TextStyle(color: Color(0xFF76716C)),
                        ),
                        const SizedBox(height: 12),
                        const ImageGallery(),
                        const SizedBox(height: 18),
                        const StatusBanner(
                          text:
                              'Adoption listings catalog. Send an '
                              'inquiry and availability will be '
                              'confirmed with you before any adoption.',
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _search,
                          onChanged: (v) => setState(() {
                            _query = v;
                            _resetPaging();
                          }),
                          decoration: InputDecoration(
                            hintText: 'Search name, breed, city, trait…',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search',
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () => setState(() {
                                      _search.clear();
                                      _query = '';
                                      _resetPaging();
                                    }),
                                  ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2DED8),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(999),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2DED8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final s in demoSpecies)
                                FilterPill(
                                  label: s,
                                  selected: _species == s,
                                  onTap: () => setState(() {
                                    _species = s;
                                    _resetPaging();
                                  }),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            AnimatedCounter(
                              value: all.length,
                              style: const TextStyle(
                                color: Color(0xFF76716C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              ' listings'
                              '${_loadingPrefs ? ' · personalising…' : ''}',
                              style: const TextStyle(
                                color: Color(0xFF76716C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ].revealed(),
                    ),
                  ),
                  if (shown.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.pets_rounded,
                        title: _favouritesOnly
                            ? 'No favourites yet'
                            : 'No listings match',
                        message: _favouritesOnly
                            ? 'Tap the heart on a pet to save it here.'
                            : 'Try a different search or species.',
                        actionLabel: 'Clear filters',
                        onAction: () => setState(() {
                          _species = 'All';
                          _query = '';
                          _search.clear();
                          _favouritesOnly = false;
                          _resetPaging();
                        }),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      sliver: SliverLayoutBuilder(
                        builder: (context, c) {
                          final cols = c.crossAxisExtent >= 900
                              ? 4
                              : c.crossAxisExtent >= 600
                              ? 3
                              : 2;
                          return SliverGrid.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                  mainAxisExtent: 300,
                                ),
                            itemCount: shown.length,
                            itemBuilder: (context, i) => ScrollReveal(
                              index: i,
                              child: _PetCard(pet: shown[i]),
                            ),
                          );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                      child: shown.length < all.length
                          ? OutlinedButton.icon(
                              onPressed: () => setState(
                                () => _visible =
                                    (_visible + DiscoverScreen.pageSize).clamp(
                                      0,
                                      all.length,
                                    ),
                              ),
                              icon: const Icon(Icons.expand_more_rounded),
                              label: Text(
                                'Load more (${all.length - shown.length} remaining)',
                              ),
                            )
                          : all.isEmpty
                          ? const SizedBox.shrink()
                          : const Text(
                              'You have seen all matching listings.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF76716C)),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  final DemoPet pet;
  const _PetCard({required this.pet});

  @override
  Widget build(BuildContext context) {
    final fav = LocalStore.discoverFavourites.contains(pet.id);
    return PressScale(
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE2DED8)),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            VetPageRoute<void>(builder: (_) => AdoptionDetailScreen(pet: pet)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    VetHero(
                      tag: VetHero.petTag('listing-${pet.id}'),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset(
                          pet.imagePath,
                          width: double.infinity,
                          height: 132,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 132,
                            color: Color(0xFFDCD1ED),
                            child: const Icon(
                              Icons.pets_rounded,
                              size: 44,
                              color: Color(0xFF171717),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: fav
                              ? 'Remove from favourites'
                              : 'Save to favourites',
                          icon: Icon(
                            fav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: Color(0xFF171717),
                            size: 20,
                          ),
                          onPressed: () =>
                              LocalStore.toggleDiscoverFavourite(pet.id),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  pet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF282828),
                  ),
                ),
                Text(
                  '${pet.breed} · ${pet.ageLabel} · ${pet.gender}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF76716C),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 14,
                      color: Color(0xFF76716C),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        pet.city,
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
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatPkr(pet.adoptionFeePkr),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF282828),
                        ),
                      ),
                    ),
                    if (pet.vaccinated)
                      const Icon(
                        Icons.verified_rounded,
                        size: 17,
                        color: Color(0xFF2F6B5E),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Adoption detail with a persistent inquiry action: signed-in
/// inquiries are saved to Firestore (`users/{uid}/adoptionInquiries`
/// and `adoptionApplications`); guests keep an on-device record.
class AdoptionDetailScreen extends StatefulWidget {
  final DemoPet pet;
  const AdoptionDetailScreen({super.key, required this.pet});

  @override
  State<AdoptionDetailScreen> createState() => _AdoptionDetailScreenState();
}

class _AdoptionDetailScreenState extends State<AdoptionDetailScreen> {
  bool _busy = false;

  DemoPet get pet => widget.pet;

  Future<void> _sendInquiry() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var where = 'on this device';
    final uid = FirebaseAuthService.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('adoptionInquiries')
            .doc(pet.id)
            .set({
              'petId': pet.id,
              'petName': pet.name,
              'species': pet.species,
              'isSample': pet.isSample,
              'status': 'submitted',
              'createdAt': FieldValue.serverTimestamp(),
            });
        await FirebaseFirestore.instance
            .collection('adoptionApplications')
            .doc('$uid-${pet.id}')
            .set({
              'applicantUid': uid,
              'listingId': pet.id,
              'petName': pet.name,
              'species': pet.species,
              'status': 'submitted',
              'message': 'Adoption inquiry for ${pet.name} (${pet.breed})',
              'createdAt': FieldValue.serverTimestamp(),
            });
        where = 'to your account';
      } catch (_) {
        where = 'on this device (cloud save failed)';
      }
    }
    await LocalStore.recordInquiry(pet.id);
    if (!mounted) return;
    setState(() => _busy = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Inquiry saved $where. '
          '${where == 'to your account' ? 'Availability for ${pet.name} will be confirmed with you next.' : 'It has not been sent yet — sign in and send it again so the shelter can confirm availability.'}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: Text(pet.name),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: LocalStore.version,
            builder: (context, _, _) {
              final fav = LocalStore.discoverFavourites.contains(pet.id);
              return IconButton(
                tooltip: fav ? 'Remove favourite' : 'Save favourite',
                icon: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: Color(0xFF171717),
                ),
                onPressed: () => LocalStore.toggleDiscoverFavourite(pet.id),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            final inquired = LocalStore.inquiries.contains(pet.id);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      VetHero(
                        tag: VetHero.petTag('listing-${pet.id}'),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            pet.imagePath,
                            width: double.infinity,
                            height: 320,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 320,
                              color: Color(0xFFDCD1ED),
                              child: const Icon(
                                Icons.pets_rounded,
                                size: 72,
                                color: Color(0xFF171717),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '${pet.name} · ${pet.breed}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF282828),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${pet.species} · ${pet.ageLabel} · ${pet.gender} · '
                    '${pet.city}',
                    style: const TextStyle(color: Color(0xFF76716C)),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in pet.traits) Chip(label: Text(t)),
                      Chip(
                        avatar: Icon(
                          pet.vaccinated
                              ? Icons.verified_rounded
                              : Icons.help_outline_rounded,
                          size: 16,
                          color: pet.vaccinated
                              ? Color(0xFF2F6B5E)
                              : Color(0xFF8A6D1F),
                        ),
                        label: Text(
                          pet.vaccinated ? 'Vaccinated' : 'Vaccination unknown',
                        ),
                      ),
                      Chip(
                        label: Text(
                          pet.neutered ? 'Neutered/spayed' : 'Not neutered',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'About',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF282828),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(pet.story, style: const TextStyle(height: 1.45)),
                  const SizedBox(height: 20),
                  ScrollReveal(
                    index: 2,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Color(0xFFE2DED8)),
                      ),
                      child: Column(
                        children: [
                          _row(
                            'Listed by',
                            pet.fromFirestore && pet.shelter.isNotEmpty
                                ? pet.shelter
                                : 'VetAware catalog listing',
                          ),
                          _row('City', pet.city),
                          _row('Adoption fee', formatPkr(pet.adoptionFeePkr)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const StatusBanner(
                    text:
                        'Catalog listing — availability is confirmed '
                        'after your inquiry, before any adoption fee '
                        'is paid.',
                  ),
                  const SizedBox(height: 20),
                  PressScale(
                    enabled: !_busy && !inquired,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: inquired
                            ? Color(0xFF2F6B5E)
                            : Color(0xFF171717),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _busy || inquired ? null : _sendInquiry,
                      icon: Icon(
                        inquired
                            ? Icons.check_circle_rounded
                            : Icons.mail_outline_rounded,
                      ),
                      label: Text(
                        _busy
                            ? 'Saving inquiry…'
                            : inquired
                            ? 'Inquiry saved'
                            : 'Send adoption inquiry',
                      ),
                    ),
                  ),
                  if (inquired) ...[
                    const SizedBox(height: 10),
                    Text(
                      FirebaseAuthService.isSignedIn
                          ? 'Your inquiry is saved. Availability will '
                                'be confirmed with you next.'
                          : 'Your inquiry is saved on this device only. '
                                'Sign in and send it again so it reaches '
                                'the shelter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF76716C)),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(k, style: const TextStyle(color: Color(0xFF76716C))),
        ),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}
