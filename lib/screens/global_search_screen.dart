import 'package:material_ui/material_ui.dart';

import '../data/demo_catalog.dart';
import '../data/doctor_directory.dart';
import '../data/learn_articles.dart';
import '../services/catalog_repository.dart';
import 'doctors_screen.dart';
import 'pet_care_awareness_screen.dart';
import 'store_screen.dart';
import '../widgets/doctor_avatar.dart';

/// Global search (SRS FR-061/F059): public doctor directory, store
/// catalog, learning articles and adoption listings. Catalog results
/// come from Firestore when seeded, otherwise the bundled catalog.
class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});
  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  String _q = '';
  List<DemoProduct> _catalogProducts = demoStoreProducts;
  List<DemoPet> _catalogPets = demoAdoptionPets;

  @override
  void initState() {
    super.initState();
    CatalogRepository.loadProducts().then((v) {
      if (mounted) setState(() => _catalogProducts = v);
    });
    CatalogRepository.loadAdoptionListings().then((v) {
      if (mounted) setState(() => _catalogPets = v);
    });
  }

  bool _hit(String hay) => hay.toLowerCase().contains(_q.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    final q = _q.trim();
    final doctors = q.isEmpty
        ? <DirectoryDoctor>[]
        : doctorDirectory
              .where(
                (d) => _hit(
                  '${d.name} ${d.specialization ?? ''} ${d.clinic} ${d.city}',
                ),
              )
              .toList();
    final products = q.isEmpty
        ? <DemoProduct>[]
        : _catalogProducts
              .where((p) => _hit('${p.name} ${p.category} ${p.species}'))
              .take(10)
              .toList();
    final articles = q.isEmpty
        ? <LearnArticle>[]
        : learnArticles
              .where((a) => _hit('${a.title} ${a.category} ${a.summary}'))
              .toList();
    final pets = q.isEmpty
        ? <DemoPet>[]
        : _catalogPets
              .where((p) => _hit('${p.name} ${p.breed} ${p.species} ${p.city}'))
              .take(10)
              .toList();
    final empty =
        q.isNotEmpty &&
        doctors.isEmpty &&
        products.isEmpty &&
        articles.isEmpty &&
        pets.isEmpty;

    Widget section(String title, List<Widget> tiles) => tiles.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ...tiles,
            ],
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Doctors, products, articles, pets…',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
          Expanded(
            child: q.isEmpty
                ? const Center(
                    child: Text(
                      'Search doctors, the store catalog, '
                      'learning articles and adoption listings.',
                    ),
                  )
                : empty
                ? Center(child: Text('No results for "$q".'))
                : ListView(
                    children: [
                      section('Doctors (public directory)', [
                        for (final d in doctors)
                          ListTile(
                            leading: IllustrativeVetAvatar(
                              seed: d.id,
                              initials: d.initials,
                              size: 44,
                            ),
                            title: Text(d.name),
                            subtitle: Text(
                              '${d.specialization ?? d.clinic} · '
                              '${d.city} · Not yet on VetAware',
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    DirectoryDoctorDetailScreen(doctor: d),
                              ),
                            ),
                          ),
                      ]),
                      section('Store catalog', [
                        for (final p in products)
                          ListTile(
                            leading: const Icon(Icons.storefront_rounded),
                            title: Text(p.name),
                            subtitle: Text('${p.category} · Rs ${p.pricePkr}'),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProductDetailScreen(product: p),
                              ),
                            ),
                          ),
                      ]),
                      section('Learning', [
                        for (final a in articles)
                          ListTile(
                            leading: const Icon(Icons.menu_book_rounded),
                            title: Text(a.title),
                            subtitle: Text(a.category),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ArticleDetailScreen(article: a),
                              ),
                            ),
                          ),
                      ]),
                      section('Adoption listings', [
                        for (final p in pets)
                          ListTile(
                            leading: const Icon(Icons.pets_rounded),
                            title: Text(p.name),
                            subtitle: Text('${p.breed} · ${p.city}'),
                            onTap: () =>
                                Navigator.of(context).pushNamed('/discover'),
                          ),
                      ]),
                      const SizedBox(height: 32),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
