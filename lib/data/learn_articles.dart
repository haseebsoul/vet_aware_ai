/// Local, bundled learning content. No network claims; every article shows
/// its source note and review date in the UI.
class LearnArticle {
  final String id;
  final String title;
  final String category;
  final String summary;
  final String imagePath;
  final int readMinutes;
  final List<String> body;
  const LearnArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.imagePath,
    required this.readMinutes,
    required this.body,
  });

  static const String sourceNote =
      'General pet-care information compiled for VetAware AI from publicly '
      'available veterinary guidance (e.g. WSAVA / RSPCA care advice). '
      'Reviewed 21 Dec 2026. It does not replace advice from your veterinarian.';
}

const List<String> learnCategories = [
  'All',
  'Nutrition',
  'Health',
  'Exercise',
  'Grooming',
  'Safety',
];

const List<LearnArticle> learnArticles = [
  LearnArticle(
    id: 'balanced-feeding',
    title: 'Feeding a balanced diet',
    category: 'Nutrition',
    summary: 'Portions, routines and foods to avoid for everyday health.',
    imagePath: 'assets/images/tip_feeding.jpg',
    readMinutes: 4,
    body: [
      'Feed a complete, species-appropriate diet in measured portions. The feeding guide on the packet is a starting point — adjust for your pet\'s age, activity and body condition, and ask your vet if you are unsure.',
      'Keep a regular routine, provide fresh water at all times, and introduce any new food gradually over about a week to avoid stomach upset.',
      'Never feed chocolate, grapes or raisins, onions, garlic, xylitol-sweetened products, cooked bones or alcohol — these can be toxic. If your pet eats something harmful, contact a vet immediately.',
      'Treats should make up only a small part of daily calories. Weigh your pet regularly; slow, steady weight change is safer than crash dieting.',
    ],
  ),
  LearnArticle(
    id: 'vaccination-basics',
    title: 'Vaccination basics',
    category: 'Health',
    summary: 'Why vaccines matter and how to keep records up to date.',
    imagePath: 'assets/images/tip_vaccine.jpg',
    readMinutes: 5,
    body: [
      'Vaccines protect pets against serious infectious diseases. Core vaccines differ by species and region, so your veterinarian will recommend a schedule for your pet.',
      'Puppies and kittens usually need a series of vaccinations, followed by boosters. Keep the dates and next-due dates recorded — VetAware AI lets you store them on each pet\'s profile.',
      'Mild sleepiness or soreness for a day after vaccination can be normal. Facial swelling, vomiting, collapse or breathing difficulty after a vaccine is an emergency — seek veterinary care immediately.',
      'If you adopt a pet with unknown history, tell your vet: they may restart the course to be safe rather than assume protection.',
    ],
  ),
  LearnArticle(
    id: 'daily-exercise',
    title: 'Daily exercise & enrichment',
    category: 'Exercise',
    summary: 'Movement and mental stimulation for body and behaviour.',
    imagePath: 'assets/images/tip_exercise.jpg',
    readMinutes: 3,
    body: [
      'Most dogs need daily walks plus play; cats benefit from short, frequent play sessions that mimic hunting. Adjust intensity for age, breed and health — senior or unwell pets need gentler plans agreed with a vet.',
      'Enrichment matters as much as exercise: puzzle feeders, sniffing games, scratching posts and safe chew toys reduce boredom and destructive behaviour.',
      'Avoid vigorous exercise in extreme heat, watch for limping or excessive panting, and build fitness gradually rather than in weekend bursts.',
    ],
  ),
  LearnArticle(
    id: 'hydration',
    title: 'Hydration & fresh water',
    category: 'Nutrition',
    summary: 'How much water pets need and warning signs to watch.',
    imagePath: 'assets/images/tip_feeding.jpg',
    readMinutes: 3,
    body: [
      'Clean, fresh water should always be available. Wash bowls daily and place water away from litter trays for cats, who often prefer separate spots.',
      'Drinking much more or much less than usual, especially with appetite or weight change, can signal illness such as kidney disease or diabetes — book a vet visit rather than waiting.',
      'Wet food contributes extra moisture. In hot weather, offer shade and extra water, and never leave a pet in a parked car.',
    ],
  ),
  LearnArticle(
    id: 'grooming-basics',
    title: 'Grooming, coat & nails',
    category: 'Grooming',
    summary: 'Brushing, bathing and nail care without the stress.',
    imagePath: 'assets/images/tip_grooming.jpg',
    readMinutes: 4,
    body: [
      'Brush regularly to remove loose hair and check the skin for lumps, redness or parasites. Long coats need more frequent brushing to prevent painful mats.',
      'Bathe only as often as needed with pet-specific shampoo; over-bathing dries the skin. Keep sessions short and positive, especially for young pets.',
      'Trim nails little and often, avoiding the quick. If you are unsure, ask a groomer or vet nurse to show you. Check ears weekly and seek advice for odour, discharge or head-shaking.',
    ],
  ),
  LearnArticle(
    id: 'home-safety',
    title: 'A pet-safe home',
    category: 'Safety',
    summary: 'Poisons, hazards and emergency preparation.',
    imagePath: 'assets/images/coco_parrot.jpg',
    readMinutes: 4,
    body: [
      'Store medicines, cleaning products, antifreeze and rodent poison out of reach. Lilies are highly toxic to cats, and many houseplants are unsafe for birds and small pets.',
      'Secure cables, small objects that can be swallowed, and balcony or window openings. Use a carrier for travel and never leave pets unattended in vehicles.',
      'Save your vet\'s number and the nearest emergency clinic in your phone. Knowing your pet\'s weight and vaccination status helps in an emergency — keep their VetAware profile current.',
    ],
  ),
  LearnArticle(
    id: 'senior-care',
    title: 'Caring for senior pets',
    category: 'Health',
    summary: 'Comfort, check-ups and quality of life in later years.',
    imagePath: 'assets/images/ginger_cat.jpg',
    readMinutes: 5,
    body: [
      'Older pets benefit from more frequent vet check-ups, often every six months, because conditions such as kidney disease, arthritis and dental disease develop gradually.',
      'Provide soft bedding, non-slip flooring, ramps where needed, and keep food, water and litter easy to reach. Gentle, regular exercise maintains muscle and mobility.',
      'Track appetite, weight, thirst, sleep and behaviour. Small changes reported early give your vet the best chance to help — note them in your pet\'s profile.',
    ],
  ),
  LearnArticle(
    id: 'dental-care',
    title: 'Teeth & dental health',
    category: 'Health',
    summary: 'Preventing dental disease before it causes pain.',
    imagePath: 'assets/images/kitten.jpg',
    readMinutes: 3,
    body: [
      'Dental disease is common and painful. Daily brushing with pet toothpaste is the gold standard; introduce it gradually with rewards.',
      'Bad breath, drooling, pawing at the mouth or dropping food can indicate dental problems that need a veterinary examination.',
      'Dental chews and diets can help but do not replace brushing or professional cleaning when your vet recommends it.',
    ],
  ),
];
