import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/demo_catalog.dart';
import 'firebase_auth_service.dart';

/// Adoption/store catalog: Firestore first, bundled seed catalog as
/// fallback.
///
/// `adoptionListings` and `products` are admin-managed collections
/// (firestore.rules: signed-in read, admin write). Until an admin
/// seeds them (Admin screen → "Seed catalog to Firestore", or
/// tool/seed_catalog.js with a service account), the bundled seed
/// catalog in lib/data/demo_catalog.dart is shown as "Catalog" /
/// "Listings" without any claim of live availability.
class CatalogRepository {
  CatalogRepository._();

  static bool get _available {
    try {
      return Firebase.apps.isNotEmpty && FirebaseAuthService.isSignedIn;
    } catch (_) {
      return false;
    }
  }

  /// True when [pets] came from Firestore rather than the seed catalog.
  static Future<List<DemoPet>> loadAdoptionListings() async {
    if (_available) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('adoptionListings')
            .get();
        final listings = snap.docs
            .where((d) => '${d.data()['status'] ?? 'available'}' != 'withdrawn')
            .map((d) => DemoPet.fromMap(d.id, d.data()))
            .toList();
        if (listings.isNotEmpty) return listings;
      } catch (_) {
        // Fall through to the bundled catalog.
      }
    }
    return demoAdoptionPets;
  }

  static Future<List<DemoProduct>> loadProducts() async {
    if (_available) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('products')
            .get();
        final products = snap.docs
            .map((d) => DemoProduct.fromMap(d.id, d.data()))
            .toList();
        if (products.isNotEmpty) return products;
      } catch (_) {
        // Fall through to the bundled catalog.
      }
    }
    return demoStoreProducts;
  }

  /// Admin-only: writes the bundled seed catalog into Firestore
  /// `adoptionListings` + `products` (rules reject non-admins).
  /// Returns the number of documents written.
  static Future<int> seedCatalogToFirestore() async {
    final db = FirebaseFirestore.instance;
    var written = 0;
    // Firestore batches cap at 500 writes; 100 documents fit easily,
    // but chunk anyway so a larger catalog keeps working.
    final writes = <Future<void> Function(WriteBatch)>[
      for (final pet in demoAdoptionPets)
        (batch) async => batch.set(
          db.collection('adoptionListings').doc(pet.id),
          pet.toFirestoreMap(),
        ),
      for (final product in demoStoreProducts)
        (batch) async => batch.set(
          db.collection('products').doc(product.id),
          product.toFirestoreMap(),
        ),
    ];
    for (var i = 0; i < writes.length; i += 400) {
      final batch = db.batch();
      for (final write in writes.skip(i).take(400)) {
        await write(batch);
        written++;
      }
      await batch.commit();
    }
    return written;
  }
}
