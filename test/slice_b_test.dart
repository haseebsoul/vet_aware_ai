import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/data/demo_catalog.dart';
import 'package:vet_aware_ai/data/doctor_directory.dart';
import 'package:vet_aware_ai/screens/cart_screen.dart';
import 'package:vet_aware_ai/screens/admin_screen.dart';
import 'package:vet_aware_ai/screens/discover_screen.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/screens/doctors_screen.dart';
import 'package:vet_aware_ai/screens/store_screen.dart';
import 'package:vet_aware_ai/services/local_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('bundled catalog has 50 listings and 50 products', () {
    expect(demoAdoptionPets.length, 50);
    expect(demoStoreProducts.length, 50);
    expect(demoAdoptionPets.every((p) => p.isSample), isTrue);
    expect(demoStoreProducts.every((p) => p.isSample), isTrue);
    expect(demoAdoptionPets.map((p) => p.id).toSet().length, 50);
    expect(demoStoreProducts.map((p) => p.id).toSet().length, 50);
    expect(
      demoAdoptionPets.map((p) => p.species).toSet().length,
      greaterThanOrEqualTo(5),
    );
    expect(
      demoStoreProducts.map((p) => p.category).toSet().length,
      greaterThanOrEqualTo(5),
    );
    expect(
      demoAdoptionPets.every((p) => p.imagePath.startsWith('assets/images/')),
      isTrue,
    );
    expect(
      demoStoreProducts.every((p) => p.imagePath.startsWith('assets/images/')),
      isTrue,
    );
    // Distinct image per product and per adoption listing.
    expect(demoStoreProducts.map((p) => p.imagePath).toSet().length, 50);
    expect(demoAdoptionPets.map((p) => p.imagePath).toSet().length, 50);
    // Seed maps carry the Firestore shape.
    expect(demoAdoptionPets.first.toFirestoreMap()['status'], 'available');
    expect(demoStoreProducts.first.toFirestoreMap()['catalogSeed'], isTrue);
    // No visible demo/sample wording in catalog copy.
    for (final pet in demoAdoptionPets) {
      expect(pet.story.toLowerCase(), isNot(contains('sample')));
      expect(pet.shelter.toLowerCase(), isNot(contains('sample')));
    }
    for (final product in demoStoreProducts) {
      expect(product.description.toLowerCase(), isNot(contains('sample')));
      expect(product.name.toLowerCase(), isNot(contains('sample')));
    }
  });

  test('public doctor directory has 24 sourced unclaimed profiles', () {
    expect(doctorDirectory.length, 24);
    expect(doctorDirectory.map((d) => d.id).toSet().length, 24);
    for (final d in doctorDirectory) {
      expect(d.sourceUrl, startsWith('https://'));
      expect(d.status, contains('not yet on VetAware'));
    }
  });

  test('ranking puts favourites and preferred species first', () {
    final fav = demoAdoptionPets.firstWhere((p) => p.species == 'Bird');
    final ranked = rankDemoPets(
      demoAdoptionPets,
      favouriteIds: {fav.id},
      preferredSpecies: {'Cat'},
      seed: 3,
    );
    expect(ranked.first.id, fav.id);
    // After the favourite, cats outrank other species.
    final firstNonCat = ranked.indexWhere(
      (p) => p.id != fav.id && p.species != 'Cat',
    );
    final catsBefore = ranked
        .take(firstNonCat)
        .where((p) => p.species == 'Cat')
        .length;
    expect(catsBefore, greaterThan(5));
  });

  test('cart totals and delivery fee', () async {
    await LocalStore.ensureLoaded();
    await LocalStore.clearCart();
    final p = demoStoreProducts.first;
    await LocalStore.addToCart(p.id, qty: 2);
    expect(LocalStore.cartCount, 2);
    expect(LocalStore.cartSubtotalPkr, p.pricePkr * 2);
    expect(deliveryFeeFor(0), 0);
    expect(deliveryFeeFor(1000), kDeliveryFeePkr);
    expect(deliveryFeeFor(kFreeDeliveryThresholdPkr), 0);
    await LocalStore.clearCart();
    expect(LocalStore.cartCount, 0);
  });

  testWidgets('discover shows adoption listings catalog', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DiscoverScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Discover'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Adoption listings catalog'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Adoption listings catalog'), findsOneWidget);
    expect(find.text('SAMPLE'), findsNothing);
    expect(find.textContaining('sample'), findsNothing);
  });

  testWidgets('doctors directory, dashboard, admin and cart render', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorsScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Find a vet'), findsOneWidget);
    expect(find.text('Registered on VetAware'), findsOneWidget);
    // Guests get an honest empty state for registered doctors.
    expect(
      find.textContaining('Sign in to see registered doctors'),
      findsOneWidget,
    );
    expect(find.textContaining('Public vet directory (24)'), findsOneWidget);
    expect(find.text('SAMPLE'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: DoctorDashboardScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Doctor account required'), findsOneWidget);
    expect(find.textContaining('SAMPLE'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: AdminScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Admin access required'), findsOneWidget);
    expect(find.textContaining('Preview with sample data'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: CartScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Cart'), findsOneWidget);
  });

  testWidgets('store shows product catalog', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StoreScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pet store'), findsOneWidget);
    expect(find.textContaining('Product catalog'), findsOneWidget);
    expect(find.text('SAMPLE'), findsNothing);
  });
}
