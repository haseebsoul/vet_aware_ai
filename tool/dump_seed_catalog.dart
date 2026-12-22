// ignore_for_file: avoid_relative_lib_imports, dangling_library_doc_comments
/// Regenerates tool/seed_catalog.json from the bundled catalog:
///
///   ~/workspace/.flutter-sdk/bin/dart tool/dump_seed_catalog.dart \
///     > tool/seed_catalog.json
import 'dart:convert';
import 'dart:io';

import '../lib/data/demo_catalog.dart';

void main() {
  final seed = {
    '_comment':
        'VetAware seed catalog. Seed into Firestore adoptionListings '
        'and products via the Admin screen seed action or '
        'tool/seed_catalog.js. See docs/CATALOG_SEEDING.md.',
    'adoptionListings': {
      for (final pet in demoAdoptionPets) pet.id: pet.toFirestoreMap(),
    },
    'products': {
      for (final product in demoStoreProducts)
        product.id: product.toFirestoreMap(),
    },
  };
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(seed));
}
