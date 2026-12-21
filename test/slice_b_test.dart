import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/data/demo_catalog.dart';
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

  test('demo catalogue has 50 sample pets and 50 sample products', () {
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

  testWidgets('discover shows sample pets with pagination control', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DiscoverScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Discover'), findsOneWidget);
    expect(find.textContaining('Sample adoption listings'), findsOneWidget);
    expect(find.text('SAMPLE'), findsWidgets);
  });

  testWidgets('doctors directory, dashboard, admin and cart render', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorsScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Find a vet'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: DoctorDashboardScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('SAMPLE MODE'), findsOneWidget);
    expect(find.text('Cases'), findsWidgets);

    await tester.pumpWidget(const MaterialApp(home: AdminScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Admin access required'), findsOneWidget);
    await tester.tap(find.text('Preview with sample data'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('SAMPLE PREVIEW'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: CartScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Cart'), findsOneWidget);
  });

  testWidgets('store shows sample products', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StoreScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pet store'), findsOneWidget);
    expect(find.textContaining('Sample catalogue'), findsOneWidget);
  });
}
