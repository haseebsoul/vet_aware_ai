/// Bundled seed catalog for Discover (adoption) and Store.
///
/// The app reads the Firestore `adoptionListings` / `products`
/// collections first (see services/catalog_repository.dart); this
/// bundled catalog is the seed/fallback shown until an admin seeds
/// those collections (tool/seed_catalog.json, docs/CATALOG_SEEDING.md).
/// UI wording therefore says "Catalog" / "Listings" and never claims
/// live shelter or vendor availability: availability is confirmed
/// after an inquiry/order. Inquiries and orders persist for real.
///
/// Each of the 50 catalog pets has its own distinct bundled photo in
/// `assets/images/pets/`; each of the 50 catalog products has its own
/// distinct tile in `assets/images/products/` (derived from the
/// credited Unsplash photos, see assets/images/CREDITS.md).
library;

/// One adoption listing (bundled seed catalog or Firestore).
class DemoPet {
  final String id;
  final String name;
  final String species; // Dog | Cat | Bird | Rabbit | Fish | Reptile
  final String breed;
  final int ageMonths;
  final String gender; // Female | Male
  final String city;
  final String shelter;
  final int adoptionFeePkr;
  final bool vaccinated;
  final bool neutered;
  final List<String> traits;
  final String story;
  final String imagePath;

  /// True for the bundled seed catalog; false for Firestore listings.
  final bool isSample;

  /// True when this listing came from Firestore `adoptionListings`.
  final bool fromFirestore;

  const DemoPet({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.ageMonths,
    required this.gender,
    required this.city,
    required this.shelter,
    required this.adoptionFeePkr,
    required this.vaccinated,
    required this.neutered,
    required this.traits,
    required this.story,
    required this.imagePath,
    this.isSample = true,
    this.fromFirestore = false,
  });

  factory DemoPet.fromMap(String id, Map<String, dynamic> d) {
    int i(String k, int fallback) => (d[k] as num?)?.toInt() ?? fallback;
    return DemoPet(
      id: id,
      name: '${d['name'] ?? d['petName'] ?? 'Pet'}',
      species: '${d['species'] ?? 'Dog'}',
      breed: '${d['breed'] ?? ''}',
      ageMonths: i('ageMonths', 12),
      gender: '${d['gender'] ?? 'Unknown'}',
      city: '${d['city'] ?? ''}',
      shelter: '${d['shelter'] ?? d['listedBy'] ?? ''}',
      adoptionFeePkr: i('adoptionFeePkr', 0),
      vaccinated: d['vaccinated'] == true,
      neutered: d['neutered'] == true,
      traits: [for (final t in (d['traits'] as List? ?? const [])) '$t'],
      story: '${d['story'] ?? d['description'] ?? ''}',
      imagePath: '${d['imagePath'] ?? 'assets/images/pets/pet_01.jpg'}',
      isSample: false,
      fromFirestore: true,
    );
  }

  /// Firestore document shape for `adoptionListings/{id}` (admin seed).
  Map<String, dynamic> toFirestoreMap() => {
    'name': name,
    'species': species,
    'breed': breed,
    'ageMonths': ageMonths,
    'gender': gender,
    'city': city,
    'shelter': shelter,
    'adoptionFeePkr': adoptionFeePkr,
    'vaccinated': vaccinated,
    'neutered': neutered,
    'traits': traits,
    'story': story,
    'imagePath': imagePath,
    'status': 'available',
    'catalogSeed': true,
  };

  String get ageLabel {
    if (ageMonths < 12) return '$ageMonths mo';
    final y = ageMonths ~/ 12;
    final m = ageMonths % 12;
    return m == 0 ? '$y yr' : '$y yr $m mo';
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'species': species,
    'breed': breed,
    'ageMonths': ageMonths,
    'gender': gender,
    'city': city,
    'shelter': shelter,
    'adoptionFeePkr': adoptionFeePkr,
    'vaccinated': vaccinated,
    'neutered': neutered,
    'traits': traits,
    'isSample': isSample,
  };
}

/// One store product (bundled seed catalog or Firestore).
class DemoProduct {
  final String id;
  final String name;
  final String
  category; // Food | Toys | Grooming | Health | Accessories | Habitat
  final String species; // Dog | Cat | Bird | Rabbit | Fish | All pets
  final int pricePkr;
  final int? compareAtPkr;
  final double rating;
  final int reviews;
  final int stock;
  final String description;
  final String imagePath;

  /// True for the bundled seed catalog; false for Firestore products.
  final bool isSample;

  /// True when this product came from Firestore `products`.
  final bool fromFirestore;

  const DemoProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.species,
    required this.pricePkr,
    this.compareAtPkr,
    required this.rating,
    required this.reviews,
    required this.stock,
    required this.description,
    required this.imagePath,
    this.isSample = true,
    this.fromFirestore = false,
  });

  factory DemoProduct.fromMap(String id, Map<String, dynamic> d) {
    int i(String k, int fallback) => (d[k] as num?)?.toInt() ?? fallback;
    return DemoProduct(
      id: id,
      name: '${d['name'] ?? 'Product'}',
      category: '${d['category'] ?? 'Accessories'}',
      species: '${d['species'] ?? 'All pets'}',
      pricePkr: i('pricePkr', 0),
      compareAtPkr: (d['compareAtPkr'] as num?)?.toInt(),
      rating: (d['rating'] as num?)?.toDouble() ?? 0,
      reviews: i('reviews', 0),
      stock: i('stock', 0),
      description: '${d['description'] ?? ''}',
      imagePath: '${d['imagePath'] ?? 'assets/images/products/product_01.jpg'}',
      isSample: false,
      fromFirestore: true,
    );
  }

  /// Firestore document shape for `products/{id}` (admin seed).
  Map<String, dynamic> toFirestoreMap() => {
    'name': name,
    'category': category,
    'species': species,
    'pricePkr': pricePkr,
    if (compareAtPkr != null) 'compareAtPkr': compareAtPkr,
    'rating': rating,
    'reviews': reviews,
    'stock': stock,
    'description': description,
    'imagePath': imagePath,
    'catalogSeed': true,
  };

  bool get inStock => stock > 0;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category,
    'species': species,
    'pricePkr': pricePkr,
    'isSample': isSample,
  };
}

const List<String> demoSpecies = [
  'All',
  'Dog',
  'Cat',
  'Bird',
  'Rabbit',
  'Fish',
  'Reptile',
];

const List<String> demoProductCategories = [
  'All',
  'Food',
  'Toys',
  'Grooming',
  'Health',
  'Accessories',
  'Habitat',
];

const _petNames = [
  'Milo',
  'Bella',
  'Max',
  'Luna',
  'Coco',
  'Ginger',
  'Rocky',
  'Daisy',
  'Simba',
  'Mochi',
  'Bruno',
  'Pepper',
  'Oreo',
  'Ruby',
  'Leo',
  'Mia',
  'Buddy',
  'Chloe',
  'Archie',
  'Willow',
  'Teddy',
  'Nala',
  'Kiki',
  'Zara',
  'Oscar',
  'Lola',
  'Felix',
  'Ivy',
  'Hugo',
  'Pearl',
  'Rex',
  'Sasha',
  'Pip',
  'Mango',
  'Snowy',
  'Clover',
  'Biscuit',
  'Hazel',
  'Apollo',
  'Freya',
  'Chotu',
  'Rani',
  'Sheru',
  'Guddi',
  'Moti',
  'Heera',
  'Kalu',
  'Chand',
  'Noor',
  'Aziz',
];

const _breedsBySpecies = <String, List<String>>{
  'Dog': [
    'Labrador Retriever',
    'German Shepherd',
    'Golden Retriever',
    'Beagle',
    'Pomeranian',
    'Indie Mix',
    'Poodle',
    'Boxer',
  ],
  'Cat': [
    'Domestic Shorthair',
    'Persian',
    'Siamese',
    'British Shorthair',
    'Maine Coon Mix',
    'Tabby',
    'Calico',
    'Russian Blue Mix',
  ],
  'Bird': [
    'Budgerigar',
    'Cockatiel',
    'African Grey',
    'Lovebird',
    'Indian Ringneck',
    'Sun Conure',
  ],
  'Rabbit': ['Holland Lop', 'Netherland Dwarf', 'Rex', 'Angora Mix', 'Dutch'],
  'Fish': ['Goldfish', 'Betta', 'Guppy Trio', 'Angelfish', 'Koi Juvenile'],
  'Reptile': ['Leopard Gecko', 'Red-Eared Slider', 'Bearded Dragon'],
};

/// Distinct photo per catalog pet, in `demo-pet-1` … `demo-pet-50` order.
/// Species cycle: Dog, Cat, Dog, Cat, Bird, Rabbit, Cat, Dog, Fish,
/// Reptile (15 dogs, 15 cats, 5 each of bird/rabbit/fish/reptile).
const _petImages = <String>[
  'assets/images/pets/pet_01.jpg',
  'assets/images/pets/pet_02.jpg',
  'assets/images/pets/pet_03.jpg',
  'assets/images/pets/pet_04.jpg',
  'assets/images/pets/pet_05.jpg',
  'assets/images/pets/pet_06.jpg',
  'assets/images/pets/pet_07.jpg',
  'assets/images/pets/pet_08.jpg',
  'assets/images/pets/pet_09.jpg',
  'assets/images/pets/pet_10.jpg',
  'assets/images/pets/pet_11.jpg',
  'assets/images/pets/pet_12.jpg',
  'assets/images/pets/pet_13.jpg',
  'assets/images/pets/pet_14.jpg',
  'assets/images/pets/pet_15.jpg',
  'assets/images/pets/pet_16.jpg',
  'assets/images/pets/pet_17.jpg',
  'assets/images/pets/pet_18.jpg',
  'assets/images/pets/pet_19.jpg',
  'assets/images/pets/pet_20.jpg',
  'assets/images/pets/pet_21.jpg',
  'assets/images/pets/pet_22.jpg',
  'assets/images/pets/pet_23.jpg',
  'assets/images/pets/pet_24.jpg',
  'assets/images/pets/pet_25.jpg',
  'assets/images/pets/pet_26.jpg',
  'assets/images/pets/pet_27.jpg',
  'assets/images/pets/pet_28.jpg',
  'assets/images/pets/pet_29.jpg',
  'assets/images/pets/pet_30.jpg',
  'assets/images/pets/pet_31.jpg',
  'assets/images/pets/pet_32.jpg',
  'assets/images/pets/pet_33.jpg',
  'assets/images/pets/pet_34.jpg',
  'assets/images/pets/pet_35.jpg',
  'assets/images/pets/pet_36.jpg',
  'assets/images/pets/pet_37.jpg',
  'assets/images/pets/pet_38.jpg',
  'assets/images/pets/pet_39.jpg',
  'assets/images/pets/pet_40.jpg',
  'assets/images/pets/pet_41.jpg',
  'assets/images/pets/pet_42.jpg',
  'assets/images/pets/pet_43.jpg',
  'assets/images/pets/pet_44.jpg',
  'assets/images/pets/pet_45.jpg',
  'assets/images/pets/pet_46.jpg',
  'assets/images/pets/pet_47.jpg',
  'assets/images/pets/pet_48.jpg',
  'assets/images/pets/pet_49.jpg',
  'assets/images/pets/pet_50.jpg',
];

const _cities = [
  'Lahore',
  'Karachi',
  'Islamabad',
  'Rawalpindi',
  'Faisalabad',
  'Multan',
  'Peshawar',
  'Quetta',
];

const _shelters = [
  'Happy Paws Shelter',
  'City Animal Rescue',
  'Second Chance Pets',
  'Kindred Tails Foundation',
];

const _traitPool = [
  'Friendly',
  'Playful',
  'Calm',
  'Litter trained',
  'Good with kids',
  'Good with other pets',
  'Curious',
  'Gentle',
  'Energetic',
  'Quiet',
  'Affectionate',
  'Independent',
];

/// 50 catalog adoption listings, generated deterministically.
final List<DemoPet> demoAdoptionPets = List<DemoPet>.generate(50, (i) {
  final speciesCycle = [
    'Dog',
    'Cat',
    'Dog',
    'Cat',
    'Bird',
    'Rabbit',
    'Cat',
    'Dog',
    'Fish',
    'Reptile',
  ];
  final species = speciesCycle[i % speciesCycle.length];
  final breeds = _breedsBySpecies[species]!;
  final name = _petNames[i];
  return DemoPet(
    id: 'demo-pet-${i + 1}',
    name: name,
    species: species,
    breed: breeds[(i ~/ 2) % breeds.length],
    ageMonths: 2 + ((i * 7) % 96),
    gender: i.isEven ? 'Female' : 'Male',
    city: _cities[i % _cities.length],
    shelter: _shelters[i % _shelters.length],
    // Fish/reptiles cheaper; dogs/cats a typical adoption fee.
    adoptionFeePkr: switch (species) {
      'Fish' => 800 + (i % 5) * 400,
      'Bird' => 3500 + (i % 6) * 900,
      'Rabbit' => 2500 + (i % 5) * 700,
      'Reptile' => 6000 + (i % 4) * 2500,
      _ => 5000 + (i % 8) * 1500,
    },
    vaccinated: i % 5 != 3,
    neutered: i % 3 != 1,
    traits: [
      _traitPool[i % _traitPool.length],
      _traitPool[(i + 4) % _traitPool.length],
      _traitPool[(i + 8) % _traitPool.length],
    ],
    story:
        '$name is listed in the VetAware adoption catalog. '
        'Send an inquiry and the listing partner will confirm '
        'availability and next steps with you.',
    imagePath: _petImages[i],
  );
});

const _productSeeds = <(String, String, String, int, String)>[
  // (name, category, species, basePricePkr, image)
  (
    'Chicken & Rice Dry Food 3kg',
    'Food',
    'Dog',
    4850,
    'assets/images/tip_feeding.jpg',
  ),
  (
    'Salmon Indoor Cat Food 1.5kg',
    'Food',
    'Cat',
    3650,
    'assets/images/tip_feeding.jpg',
  ),
  (
    'Puppy Starter Kibble 2kg',
    'Food',
    'Dog',
    4200,
    'assets/images/bella_dog.jpg',
  ),
  (
    'Kitten Milk Replacer 300g',
    'Food',
    'Cat',
    1950,
    'assets/images/kitten.jpg',
  ),
  (
    'Parrot Seed & Nut Mix 1kg',
    'Food',
    'Bird',
    1450,
    'assets/images/coco_parrot.jpg',
  ),
  ('Timothy Hay Bale 1kg', 'Food', 'Rabbit', 950, 'assets/images/rabbit.jpg'),
  (
    'Tropical Fish Flakes 100g',
    'Food',
    'Fish',
    650,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Wet Food Pouch Variety 12-pack',
    'Food',
    'Cat',
    2400,
    'assets/images/luna_cat.jpg',
  ),
  (
    'Dental Chew Sticks 28-pack',
    'Food',
    'Dog',
    1250,
    'assets/images/max_dog.jpg',
  ),
  (
    'Freeze-Dried Chicken Treats',
    'Food',
    'All pets',
    1100,
    'assets/images/tip_feeding.jpg',
  ),
  ('Squeaky Plush Bone Toy', 'Toys', 'Dog', 750, 'assets/images/max_dog.jpg'),
  ('Catnip Mouse Trio', 'Toys', 'Cat', 550, 'assets/images/ginger_cat.jpg'),
  (
    'Interactive Feather Wand',
    'Toys',
    'Cat',
    890,
    'assets/images/luna_cat.jpg',
  ),
  ('Rope Tug Toy', 'Toys', 'Dog', 990, 'assets/images/bella_dog.jpg'),
  (
    'Foraging Puzzle Ball',
    'Toys',
    'Bird',
    1350,
    'assets/images/coco_parrot.jpg',
  ),
  ('Willow Chew Bundle', 'Toys', 'Rabbit', 600, 'assets/images/rabbit.jpg'),
  (
    'Rubber Treat Dispenser',
    'Toys',
    'Dog',
    1150,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Laser Pointer Toy (pet-safe)',
    'Toys',
    'Cat',
    700,
    'assets/images/kitten.jpg',
  ),
  (
    'Oatmeal Pet Shampoo 500ml',
    'Grooming',
    'All pets',
    1350,
    'assets/images/tip_grooming.jpg',
  ),
  (
    'Deshedding Brush',
    'Grooming',
    'Dog',
    1600,
    'assets/images/tip_grooming.jpg',
  ),
  (
    'Cat Grooming Glove',
    'Grooming',
    'Cat',
    850,
    'assets/images/ginger_cat.jpg',
  ),
  (
    'Nail Clipper with Guard',
    'Grooming',
    'All pets',
    950,
    'assets/images/tip_grooming.jpg',
  ),
  (
    'Ear Cleaning Solution 120ml',
    'Grooming',
    'All pets',
    1050,
    'assets/images/tip_grooming.jpg',
  ),
  ('Paw Balm 50g', 'Grooming', 'Dog', 800, 'assets/images/bella_dog.jpg'),
  (
    'Waterless Foam Shampoo',
    'Grooming',
    'Cat',
    1200,
    'assets/images/luna_cat.jpg',
  ),
  (
    'Flea & Tick Spot-On (3 doses)',
    'Health',
    'Dog',
    3200,
    'assets/images/tip_vaccine.jpg',
  ),
  (
    'Flea & Tick Spot-On for Cats',
    'Health',
    'Cat',
    2950,
    'assets/images/tip_vaccine.jpg',
  ),
  (
    'Deworming Tablets (4-pack)',
    'Health',
    'All pets',
    900,
    'assets/images/tip_vaccine.jpg',
  ),
  (
    'Multivitamin Chews 60-count',
    'Health',
    'Dog',
    2100,
    'assets/images/tip_vaccine.jpg',
  ),
  (
    'Hairball Control Paste',
    'Health',
    'Cat',
    1150,
    'assets/images/ginger_cat.jpg',
  ),
  (
    'Probiotic Powder 100g',
    'Health',
    'All pets',
    1750,
    'assets/images/tip_feeding.jpg',
  ),
  (
    'Joint Support Supplement',
    'Health',
    'Dog',
    3400,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Wound Care Spray 100ml',
    'Health',
    'All pets',
    1300,
    'assets/images/tip_vaccine.jpg',
  ),
  (
    'Adjustable Nylon Collar',
    'Accessories',
    'Dog',
    950,
    'assets/images/max_dog.jpg',
  ),
  (
    'Breakaway Cat Collar',
    'Accessories',
    'Cat',
    650,
    'assets/images/luna_cat.jpg',
  ),
  (
    'No-Pull Harness (Medium)',
    'Accessories',
    'Dog',
    2450,
    'assets/images/bella_dog.jpg',
  ),
  (
    'Retractable Leash 5m',
    'Accessories',
    'Dog',
    1850,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Stainless Steel Bowl Set',
    'Accessories',
    'All pets',
    1400,
    'assets/images/tip_feeding.jpg',
  ),
  (
    'Automatic Water Fountain 2L',
    'Accessories',
    'Cat',
    5650,
    'assets/images/kitten.jpg',
  ),
  (
    'Pet Carrier (Airline Cabin)',
    'Accessories',
    'All pets',
    6850,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'ID Tag Engraved',
    'Accessories',
    'All pets',
    750,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Orthopaedic Pet Bed (Large)',
    'Habitat',
    'Dog',
    8900,
    'assets/images/max_dog.jpg',
  ),
  (
    'Cat Scratching Post Tower',
    'Habitat',
    'Cat',
    6450,
    'assets/images/ginger_cat.jpg',
  ),
  ('Covered Litter Box', 'Habitat', 'Cat', 3850, 'assets/images/luna_cat.jpg'),
  (
    'Clumping Cat Litter 10kg',
    'Habitat',
    'Cat',
    2250,
    'assets/images/kitten.jpg',
  ),
  (
    'Bird Cage with Stand',
    'Habitat',
    'Bird',
    12450,
    'assets/images/coco_parrot.jpg',
  ),
  (
    'Rabbit Playpen Panels',
    'Habitat',
    'Rabbit',
    4950,
    'assets/images/rabbit.jpg',
  ),
  (
    'Aquarium Starter Kit 40L',
    'Habitat',
    'Fish',
    14850,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Reptile Heat Lamp Kit',
    'Habitat',
    'Reptile',
    4250,
    'assets/images/tip_exercise.jpg',
  ),
  (
    'Cooling Mat (Summer)',
    'Habitat',
    'Dog',
    2750,
    'assets/images/tip_exercise.jpg',
  ),
];

/// 50 catalog store products, generated deterministically from curated seeds.
final List<DemoProduct> demoStoreProducts = List<DemoProduct>.generate(50, (i) {
  final seed = _productSeeds[i % _productSeeds.length];
  // First pass uses seeds as-is; prices vary slightly per index so the
  // catalogue does not look copy-pasted if seeds ever wrap.
  final price = seed.$4 + ((i ~/ _productSeeds.length) * 150);
  return DemoProduct(
    id: 'demo-product-${i + 1}',
    name: seed.$1,
    category: seed.$2,
    species: seed.$3,
    pricePkr: price,
    compareAtPkr: i % 3 == 0 ? (price * 1.25).round() : null,
    rating: 3.9 + ((i * 13) % 11) / 10, // 3.9 – 4.9
    reviews: 12 + ((i * 37) % 480),
    stock: i % 11 == 7 ? 0 : 3 + ((i * 7) % 40),
    description:
        '${seed.$1} — catalog entry for ${seed.$3.toLowerCase()} care. '
        'Availability is confirmed when your order is placed.',
    // Distinct tile per product (assets/images/products/), generated
    // from the credited species photo; see tool/make_product_tiles.py.
    imagePath:
        'assets/images/products/product_${(i + 1).toString().padLeft(2, '0')}.jpg',
  );
});

/// Personalised ranking for Discover: favourites first, then pets matching
/// the species the user already owns / prefers, then a seed-based shuffle so
/// pull-to-refresh visibly re-ranks the feed.
List<DemoPet> rankDemoPets(
  List<DemoPet> pets, {
  Set<String> favouriteIds = const {},
  Set<String> preferredSpecies = const {},
  int seed = 0,
}) {
  int jitter(DemoPet p) {
    // Deterministic pseudo-random jitter from id + seed.
    var h = seed * 31;
    for (final c in p.id.codeUnits) {
      h = (h * 33 + c) & 0x7fffffff;
    }
    return h % 1000;
  }

  final ranked = [...pets];
  ranked.sort((a, b) {
    int score(DemoPet p) =>
        (favouriteIds.contains(p.id) ? 100000 : 0) +
        (preferredSpecies.contains(p.species) ? 10000 : 0) +
        jitter(p);
    return score(b).compareTo(score(a));
  });
  return ranked;
}

DemoPet? demoPetById(String id) {
  for (final p in demoAdoptionPets) {
    if (p.id == id) return p;
  }
  return null;
}

DemoProduct? demoProductById(String id) {
  for (final p in demoStoreProducts) {
    if (p.id == id) return p;
  }
  return null;
}
