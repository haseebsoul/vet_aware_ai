import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';

/// Slice C: LocalStore cart/orders/appointments (plus favourites,
/// wishlist and inquiries in the same store) are namespaced by
/// Firebase UID. Two simulated accounts on one device must never see
/// each other's records, logout clears memory, and pre-isolation
/// legacy records are migrated/preserved instead of dropped.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const uidA = 'uid-account-a';
  const uidB = 'uid-account-b';

  // Simulated Firebase session: changing this is an account switch.
  String? currentUid;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStore.clearSessionLocalState();
    currentUid = null;
    LocalStore.debugUidResolver = () => currentUid;
  });

  tearDown(() {
    LocalStore.debugUidResolver = null;
    LocalStore.clearSessionLocalState();
  });

  Future<void> seedAccountA() async {
    currentUid = uidA;
    await LocalStore.ensureLoaded();
    await LocalStore.addToCart('product-a', qty: 2);
    await LocalStore.toggleWishlist('product-a');
    await LocalStore.toggleDiscoverFavourite('pet-a');
    await LocalStore.addLocalOrder({'id': 'order-a', 'totalPkr': 1200});
    await LocalStore.addLocalAppointment({
      'id': 'appt-a',
      'ownerUid': uidA,
      'petName': 'A pet',
      'status': 'requested',
    });
  }

  void expectAccountAVisible() {
    expect(LocalStore.activeUid, uidA);
    expect(LocalStore.cart, {'product-a': 2});
    expect(LocalStore.wishlist, {'product-a'});
    expect(LocalStore.discoverFavourites, {'pet-a'});
    expect(LocalStore.localOrders.map((o) => o['id']), ['order-a']);
    expect(LocalStore.localOrders.single['ownerUid'], uidA);
    expect(LocalStore.localAppointments.map((a) => a['id']), ['appt-a']);
  }

  void expectEmpty() {
    expect(LocalStore.cart, isEmpty);
    expect(LocalStore.cartCount, 0);
    expect(LocalStore.wishlist, isEmpty);
    expect(LocalStore.discoverFavourites, isEmpty);
    expect(LocalStore.inquiries, isEmpty);
    expect(LocalStore.localOrders, isEmpty);
    expect(LocalStore.localAppointments, isEmpty);
  }

  test('account B cannot see account A cart/orders/appointments', () async {
    await seedAccountA();
    expectAccountAVisible();

    // Logout clears memory immediately, before anyone else signs in.
    LocalStore.clearSessionLocalState();
    expect(LocalStore.activeUid, isNull);
    expectEmpty();

    // Account B signs in on the same device: starts empty.
    currentUid = uidB;
    await LocalStore.loadForUser(uidB);
    expect(LocalStore.activeUid, uidB);
    expectEmpty();

    await LocalStore.addToCart('product-b', qty: 1);
    await LocalStore.addLocalOrder({'id': 'order-b', 'totalPkr': 500});
    await LocalStore.addLocalAppointment({
      'id': 'appt-b',
      'ownerUid': uidB,
      'petName': 'B pet',
      'status': 'requested',
    });
    expect(LocalStore.cart, {'product-b': 1});
    expect(LocalStore.localOrders.map((o) => o['id']), ['order-b']);
    expect(LocalStore.localAppointments.map((a) => a['id']), ['appt-b']);

    // Direct switch back to A (no explicit load call): ensureLoaded
    // detects the UID change and restores only A's records.
    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expectAccountAVisible();

    // And B's records are still intact and separate.
    currentUid = uidB;
    await LocalStore.ensureLoaded();
    expect(LocalStore.cart, {'product-b': 1});
    expect(LocalStore.localOrders.map((o) => o['id']), ['order-b']);
    expect(LocalStore.localAppointments.map((a) => a['id']), ['appt-b']);

    // Everything is stored under UID-namespaced keys; the unscoped
    // legacy keys are never written.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('slice_b_cart::$uidA'), isNotNull);
    expect(prefs.getString('slice_b_cart::$uidB'), isNotNull);
    expect(prefs.getString('slice_b_local_orders::$uidA'), isNotNull);
    expect(prefs.getString('slice_b_local_appointments::$uidB'), isNotNull);
    expect(prefs.containsKey('slice_b_cart'), isFalse);
    expect(prefs.containsKey('slice_b_local_orders'), isFalse);
    expect(prefs.containsKey('slice_b_local_appointments'), isFalse);
  });

  test('guest session sees none of the signed-in account data', () async {
    await seedAccountA();
    LocalStore.clearSessionLocalState();

    currentUid = null;
    await LocalStore.ensureLoaded();
    expect(LocalStore.activeUid, isNull);
    expectEmpty();

    // The account's records return when it signs back in.
    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expectAccountAVisible();
  });

  test('mutation after an account switch writes only to the new '
      'account namespace', () async {
    await seedAccountA();

    // Switch to B and mutate without any explicit load: the mutation
    // must not read or overwrite A's cart.
    currentUid = uidB;
    await LocalStore.addToCart('product-b', qty: 3);
    expect(LocalStore.cart, {'product-b': 3});

    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expect(LocalStore.cart, {'product-a': 2});
  });

  test('legacy unscoped records migrate to the first signed-in '
      'account, other-owner records are preserved for their owner', () async {
    SharedPreferences.setMockInitialValues({
      'slice_b_cart': jsonEncode({'legacy-product': 4}),
      'slice_b_wishlist': ['legacy-product'],
      'slice_b_local_orders': jsonEncode([
        {'id': 'legacy-order-unowned', 'totalPkr': 900},
        {'id': 'legacy-order-b', 'ownerUid': uidB, 'totalPkr': 700},
      ]),
      'slice_b_local_appointments': jsonEncode([
        {'id': 'legacy-appt-a', 'ownerUid': uidA, 'status': 'requested'},
        {'id': 'legacy-appt-guest', 'ownerUid': 'guest', 'status': 'requested'},
        {'id': 'legacy-appt-b', 'ownerUid': uidB, 'status': 'requested'},
      ]),
    });
    LocalStore.clearSessionLocalState();

    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expect(LocalStore.cart, {'legacy-product': 4});
    expect(LocalStore.wishlist, {'legacy-product'});
    expect(LocalStore.localOrders.map((o) => o['id']), [
      'legacy-order-unowned',
    ]);
    expect(LocalStore.localAppointments.map((a) => a['id']), [
      'legacy-appt-a',
      'legacy-appt-guest',
    ]);

    final prefs = await SharedPreferences.getInstance();
    // Claimed collections are namespaced and the legacy copies gone.
    expect(prefs.getString('slice_b_cart::$uidA'), isNotNull);
    expect(prefs.containsKey('slice_b_cart'), isFalse);
    expect(prefs.containsKey('slice_b_wishlist'), isFalse);
    // B's records remain preserved under the legacy keys, invisible
    // to A, until B claims them.
    final legacyOrders =
        jsonDecode(prefs.getString('slice_b_local_orders')!) as List;
    expect(legacyOrders.map((o) => (o as Map)['id']), ['legacy-order-b']);
    final legacyAppts =
        jsonDecode(prefs.getString('slice_b_local_appointments')!) as List;
    expect(legacyAppts.map((a) => (a as Map)['id']), ['legacy-appt-b']);

    // B signs in: claims its own legacy records, sees none of A's.
    currentUid = uidB;
    await LocalStore.ensureLoaded();
    expect(LocalStore.cart, isEmpty);
    expect(LocalStore.wishlist, isEmpty);
    expect(LocalStore.localOrders.map((o) => o['id']), ['legacy-order-b']);
    expect(LocalStore.localAppointments.map((a) => a['id']), ['legacy-appt-b']);
    expect(prefs.containsKey('slice_b_local_orders'), isFalse);
    expect(prefs.containsKey('slice_b_local_appointments'), isFalse);

    // A's migrated records are still there afterwards.
    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expect(LocalStore.cart, {'legacy-product': 4});
    expect(LocalStore.localOrders.map((o) => o['id']), [
      'legacy-order-unowned',
    ]);
  });

  test('guest load does not claim legacy records', () async {
    SharedPreferences.setMockInitialValues({
      'slice_b_cart': jsonEncode({'legacy-product': 1}),
      'slice_b_local_orders': jsonEncode([
        {'id': 'legacy-order', 'totalPkr': 100},
      ]),
    });
    LocalStore.clearSessionLocalState();

    currentUid = null;
    await LocalStore.ensureLoaded();
    expectEmpty();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('slice_b_cart'), isTrue);
    expect(prefs.containsKey('slice_b_local_orders'), isTrue);

    // First signed-in account still gets them.
    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expect(LocalStore.cart, {'legacy-product': 1});
    expect(LocalStore.localOrders.map((o) => o['id']), ['legacy-order']);
  });

  test('foreign record inside a namespace is hidden and relocated '
      'to its owner', () async {
    SharedPreferences.setMockInitialValues({
      'slice_b_local_appointments::$uidA': jsonEncode([
        {'id': 'appt-a', 'ownerUid': uidA, 'status': 'requested'},
        {'id': 'appt-b', 'ownerUid': uidB, 'status': 'requested'},
      ]),
    });
    LocalStore.clearSessionLocalState();

    currentUid = uidA;
    await LocalStore.ensureLoaded();
    expect(LocalStore.localAppointments.map((a) => a['id']), ['appt-a']);

    currentUid = uidB;
    await LocalStore.ensureLoaded();
    expect(LocalStore.localAppointments.map((a) => a['id']), ['appt-b']);
  });
}
