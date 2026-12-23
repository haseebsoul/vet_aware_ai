import 'package:material_ui/material_ui.dart';

import '../data/demo_catalog.dart';

/// Scrollable category image gallery (Discover + Home).
///
/// Uses ONLY bundled assets already credited in
/// `assets/images/CREDITS.md` (Unsplash License, free to use).
/// No Adobe/Google hotlinking, no network images: the gallery works
/// offline and every photo is already in the app bundle.
class GalleryItem {
  final String title;
  final String subtitle;
  final String category;
  final String imagePath;
  const GalleryItem(this.title, this.subtitle, this.category, this.imagePath);
}

const galleryCategories = [
  'All',
  'Dogs',
  'Cats',
  'Grooming',
  'Vaccination',
  'Clinic',
];

List<GalleryItem> buildGalleryItems() {
  final items = <GalleryItem>[];
  for (final p in demoAdoptionPets.where((p) => p.species == 'Dog').take(12)) {
    items.add(
      GalleryItem(p.name, '${p.breed} · ${p.city}', 'Dogs', p.imagePath),
    );
  }
  for (final p in demoAdoptionPets.where((p) => p.species == 'Cat').take(12)) {
    items.add(
      GalleryItem(p.name, '${p.breed} · ${p.city}', 'Cats', p.imagePath),
    );
  }
  const grooming = [
    (
      'Bath & brush time',
      'Gentle grooming keeps coats healthy',
      'assets/images/tip_grooming.jpg',
    ),
    (
      'Happy, clean paws',
      'Regular paw and nail care',
      'assets/images/bella_dog.jpg',
    ),
    (
      'Cat coat care',
      'Brushing reduces hairballs',
      'assets/images/ginger_cat.jpg',
    ),
    (
      'Fresh & fluffy',
      'Bath routines for sensitive skin',
      'assets/images/luna_cat.jpg',
    ),
  ];
  for (final g in grooming) {
    items.add(GalleryItem(g.$1, g.$2, 'Grooming', g.$3));
  }
  const vaccination = [
    (
      'Vaccination visit',
      'Keep boosters on schedule',
      'assets/images/tip_vaccine.jpg',
    ),
    (
      'Protected & playful',
      'Vaccinated pets stay safer',
      'assets/images/max_dog.jpg',
    ),
    (
      'Kitten first shots',
      'Early protection matters',
      'assets/images/kitten.jpg',
    ),
  ];
  for (final v in vaccination) {
    items.add(GalleryItem(v.$1, v.$2, 'Vaccination', v.$3));
  }
  const clinic = [
    (
      'Clinic care moments',
      'Illustrative care photo',
      'assets/images/tip_vaccine.jpg',
    ),
    (
      'Gentle handling',
      'Illustrative care photo',
      'assets/images/tip_grooming.jpg',
    ),
    (
      'Healthy feeding',
      'Illustrative care photo',
      'assets/images/tip_feeding.jpg',
    ),
    (
      'Daily exercise',
      'Illustrative care photo',
      'assets/images/tip_exercise.jpg',
    ),
  ];
  for (final c in clinic) {
    items.add(GalleryItem(c.$1, c.$2, 'Clinic', c.$3));
  }
  return items;
}

class ImageGallery extends StatefulWidget {
  /// Max tiles shown before "Show more" (keeps Home light).
  final int initialCount;
  const ImageGallery({super.key, this.initialCount = 12});

  @override
  State<ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends State<ImageGallery> {
  String _category = 'All';
  late int _visible = widget.initialCount;
  final _items = buildGalleryItems();

  List<GalleryItem> get _filtered => _category == 'All'
      ? _items
      : _items.where((i) => i.category == _category).toList();

  void _open(GalleryItem item) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Image.asset(item.imagePath, height: 320, fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.category} · ${item.subtitle}',
                    style: const TextStyle(color: Color(0xFF76716C)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Bundled photo · Unsplash License (free to use), '
                    'credited in assets/images/CREDITS.md',
                    style: TextStyle(fontSize: 11, color: Color(0xFF76716C)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final shown = filtered.take(_visible).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in galleryCategories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    selectedColor: const Color(0xFF171717),
                    labelStyle: TextStyle(
                      color: _category == c
                          ? Colors.white
                          : const Color(0xFF282828),
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() {
                      _category = c;
                      _visible = widget.initialCount;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 600
                ? 3
                : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 190,
              ),
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final item = shown[i];
                return InkWell(
                  onTap: () => _open(item),
                  borderRadius: BorderRadius.circular(22),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          item.imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: const Color(0xFFDCD1ED),
                            child: const Icon(Icons.pets_rounded, size: 40),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 22, 12, 10),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black54],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  item.category,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        if (shown.length < filtered.length) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() => _visible += widget.initialCount),
            icon: const Icon(Icons.expand_more_rounded),
            label: Text(
              'Show more photos (${filtered.length - shown.length} remaining)',
            ),
          ),
        ],
      ],
    );
  }
}
