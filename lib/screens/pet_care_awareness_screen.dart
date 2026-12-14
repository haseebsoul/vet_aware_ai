import 'package:flutter/material.dart';

import '../widgets/vetaware_ui.dart';

import 'package:url_launcher/url_launcher.dart';

class _Article {
  final String title, summary, category, body, source, sourceName;
  final List<String> species;
  const _Article(
    this.title,
    this.summary,
    this.category,
    this.body,
    this.source,
    this.sourceName,
    this.species,
  );
}

const _articles = <_Article>[
  _Article(
    'Vaccination conversations',
    'Keep a record and ask your veterinarian which vaccines fit your pet.',
    'Preventive care',
    'Vaccination plans depend on the animal and its circumstances. Keep dates and records together, and discuss timing and risks with a veterinarian who knows your pet. This overview is general education, not an individual schedule.',
    'https://avma.org/resources-tools/pet-owners/petcare/vaccinations',
    'American Veterinary Medical Association',
    ['dogs', 'cats'],
  ),
  _Article(
    'Choosing food with your care team',
    'Food needs vary with species, life stage, lifestyle and health.',
    'Nutrition',
    'A pet’s nutritional needs are individual. Bring the current food label and feeding routine to regular veterinary visits, and ask before making a major diet change or starting a weight plan. Avoid using a generic calorie target as a substitute for individual advice.',
    'https://www.aaha.org/resources/healthy-tails-how-to-choose-the-right-food-for-your-pet/',
    'American Animal Hospital Association',
    ['dogs', 'cats'],
  ),
  _Article(
    'Gentle dental care',
    'Changes in breath, chewing or gums are worth discussing with a veterinarian.',
    'Dental care',
    'Dental problems may be present below the gumline even when teeth look normal. If your pet shows oral discomfort, ask a veterinarian before starting brushing. Home brushing can help remove plaque, but it does not replace professional dental care.',
    'https://avma.org/petdental',
    'American Veterinary Medical Association',
    ['dogs', 'cats'],
  ),
  _Article(
    'Everyday hygiene around pets',
    'Simple cleaning habits help keep shared spaces comfortable.',
    'Safety and hygiene',
    'Pick up and dispose of pet waste, clean animal supplies regularly, and wash hands after handling pets or their food and waste. Ask your veterinarian about parasite prevention suited to your pet and local circumstances.',
    'https://www.cdc.gov/healthy-pets/about/',
    'Centers for Disease Control and Prevention',
    ['dogs', 'cats', 'other'],
  ),
  _Article(
    'Fleas and tapeworm prevention',
    'Ask your clinic about an appropriate parasite-control plan.',
    'Parasite prevention',
    'Fleas can play a role in the spread of a tapeworm infection in dogs and cats. A veterinarian can advise on suitable flea control and what to do if you notice possible signs. Do not use a product unless it is labeled for your pet and approved for their circumstances.',
    'https://www.cdc.gov/dipylidium/about/index.html',
    'Centers for Disease Control and Prevention',
    ['dogs', 'cats'],
  ),
  _Article(
    'Movement and enrichment',
    'Choose enjoyable activities that fit your pet’s abilities.',
    'Exercise and enrichment',
    'Play and activity should suit your pet’s species, age, fitness and health. Ask your veterinarian for guidance when starting a new routine, especially if your pet has mobility changes or a health condition. Stop and seek advice if activity causes concerning symptoms.',
    'https://www.aaha.org/resources/2021-aaha-nutrition-and-weight-management-guidelines/prevention-of-obesity/',
    'American Animal Hospital Association',
    ['dogs', 'cats'],
  ),
];

class PetCareAwarenessScreen extends StatefulWidget {
  const PetCareAwarenessScreen({super.key});
  @override
  State<PetCareAwarenessScreen> createState() => _PetCareAwarenessScreenState();
}

class _PetCareAwarenessScreenState extends State<PetCareAwarenessScreen> {
  final _search = TextEditingController();
  String? _category;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _articles.map((a) => a.category).toSet().toList();
    final query = _search.text.trim().toLowerCase();
    final visible = _articles
        .where(
          (a) =>
              (_category == null || a.category == _category) &&
              (query.isEmpty ||
                  '${a.title} ${a.summary} ${a.category} ${a.body} ${a.species.join(' ')}'
                      .toLowerCase()
                      .contains(query)),
        )
        .toList();
    final featured = visible.isNotEmpty ? visible.first : _articles.first;
    return VetAwareUiScope(
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FAFC),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 860;
              final inset = wide ? 44.0 : 20.0;
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1160),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(inset, 26, inset, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pet Care Academy',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      color: const Color(0xFF243447),
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: 7),
                              const Text(
                                'Trusted guidance for the everyday moments of caring for your pet.',
                                style: TextStyle(
                                  color: Color(0xFF65758B),
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextField(
                                controller: _search,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.search),
                                  hintText: 'Search the care library',
                                  suffixIcon: _search.text.isEmpty
                                      ? null
                                      : IconButton(
                                          onPressed: () {
                                            _search.clear();
                                            setState(() {});
                                          },
                                          icon: const Icon(Icons.close),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 13),
                              SizedBox(
                                height: 46,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: FilterChip(
                                        label: const Text('All topics'),
                                        selected: _category == null,
                                        onSelected: (_) =>
                                            setState(() => _category = null),
                                      ),
                                    ),
                                    for (final category in categories)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: FilterChip(
                                          label: Text(category),
                                          selected: _category == category,
                                          onSelected: (v) => setState(
                                            () =>
                                                _category = v ? category : null,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              Material(
                                color: const Color(0xFFE4F6F3),
                                borderRadius: BorderRadius.circular(22),
                                child: InkWell(
                                  onTap: () => _openArticle(context, featured),
                                  borderRadius: BorderRadius.circular(22),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: wide ? 92 : 64,
                                          height: wide ? 92 : 64,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.health_and_safety_outlined,
                                            color: const Color(0xFF16B8A6),
                                            size: wide ? 42 : 30,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'FEATURED FIELD GUIDE',
                                                style: TextStyle(
                                                  color: Color(0xFF16B8A6),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: .9,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                featured.title,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge
                                                    ?.copyWith(
                                                      color: const Color(
                                                        0xFF243447,
                                                      ),
                                                    ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                featured.summary,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Color(0xFF65758B),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_outward_rounded,
                                          color: Color(0xFF16B8A6),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Explore the library',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            color: const Color(0xFF243447),
                                          ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.auto_stories_outlined,
                                    color: Color(0xFF65758B),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'General education only. This information is not a diagnosis or a substitute for advice from your veterinarian.',
                                style: TextStyle(
                                  color: Color(0xFF65758B),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    const SliverFillRemaining(
                      child: Center(
                        child: Text('No articles match that search.'),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, 28),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final article = visible[index];
                          final icons = [
                            Icons.water_drop_outlined,
                            Icons.restaurant_outlined,
                            Icons.health_and_safety_outlined,
                            Icons.clean_hands_outlined,
                            Icons.pets_outlined,
                            Icons.directions_run_rounded,
                          ];
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _openArticle(context, article),
                              child: Padding(
                                padding: const EdgeInsets.all(17),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE4F6F3),
                                            borderRadius: BorderRadius.circular(
                                              13,
                                            ),
                                          ),
                                          child: Icon(
                                            icons[index % icons.length],
                                            color: const Color(0xFF16B8A6),
                                          ),
                                        ),
                                        const Spacer(),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          color: Color(0xFF65758B),
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      article.category.toUpperCase(),
                                      style: const TextStyle(
                                        color: Color(0xFF16B8A6),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: .7,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      article.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 5),
                                    Expanded(
                                      child: Text(
                                        article.summary,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF65758B),
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      article.species.join(' ? '),
                                      style: const TextStyle(
                                        color: Color(0xFF65758B),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }, childCount: visible.length),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: wide ? 2 : 1,
                          mainAxisExtent: 202,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openArticle(
    BuildContext context,
    _Article article,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                article.title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                '${article.category} • ${article.species.join(', ')} • Reviewed December 2026',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(article.body, style: const TextStyle(height: 1.5)),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  final uri = Uri.parse(article.source);
                  if (!await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      ) &&
                      context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not open the reference.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new),
                label: Text('Source: ${article.sourceName}'),
              ),
              const SizedBox(height: 8),
              const Text(
                'General education only. For advice tailored to your pet, contact a veterinarian.',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
