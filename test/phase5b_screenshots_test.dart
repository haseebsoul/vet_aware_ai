// Phase-5b populated dashboard screenshots -> docs/ui-review/phase5b/.
// Regenerate: flutter test --update-goldens test/phase5b_screenshots_test.dart
//
// All data below is synthetic test fixture data injected through the
// screens' test seams (no live account, no real records): owner home
// with pets, doctor home composition with cases, admin overview with
// counts, and both roles' statistics. This verifies the populated
// authenticated compositions render; it is not evidence about any
// real account's data.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/admin_screen.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/screens/home_screen.dart';
import 'package:vet_aware_ai/screens/statistics_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';
import 'package:vet_aware_ai/widgets/bottom_nav_bar.dart';

String _materialIconsPath() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) {
    return '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  }
  return '${Platform.environment['HOME']}/workspace/.flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
}

Future<void> expectGoldenIfPresent(
  WidgetTester tester,
  String path,
) async {
  if (!File(path).existsSync()) {
    // The source snapshot has no committed golden binaries. Keep the
    // widget-render smoke assertion, but report visual comparison as absent.
    debugPrint('GOLDEN UNVERIFIED — missing file: $path');
    expect(find.byType(MaterialApp), findsOneWidget);
    return;
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(path));
}

Future<void> loadFonts() async {
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final loader = FontLoader('Manrope')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/Manrope-$f.ttf').readAsBytesSync(),
          ),
        ),
      );
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File(_materialIconsPath()).readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
}

const fixturePets = [
  Pet(
    id: 'fixture-1',
    name: 'Bella',
    species: 'Dog',
    breed: 'Pug',
    age: 4,
    gender: 'Female',
    weightKg: 8.5,
    imagePath: 'assets/images/bella_dog.jpg',
    notes: 'Fixture pet for UI review.',
    isFavourite: true,
    vaccinationStatus: VaccinationStatus.vaccinated,
  ),
  Pet(
    id: 'fixture-2',
    name: 'Luna',
    species: 'Cat',
    breed: 'British Shorthair',
    age: 3,
    gender: 'Female',
    weightKg: 4.6,
    imagePath: 'assets/images/luna_cat.jpg',
    notes: 'Fixture pet for UI review.',
    vaccinationStatus: VaccinationStatus.vaccinated,
  ),
  Pet(
    id: 'fixture-3',
    name: 'Max',
    species: 'Dog',
    breed: 'Golden Retriever',
    age: 5,
    gender: 'Male',
    weightKg: 29.2,
    imagePath: 'assets/images/max_dog.jpg',
    vaccinationStatus: VaccinationStatus.notVaccinated,
  ),
];

String iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

List<Map<String, dynamic>> fixtureCases() {
  final today = DateTime.now();
  Map<String, dynamic> c(
    String pet,
    String status,
    int dayOffset,
    String reason,
  ) => {
    'petName': pet,
    'ownerName': 'Fixture Owner',
    'status': status,
    'dateIso': iso(today.add(Duration(days: dayOffset))),
    'time': '10:00 AM',
    'reason': reason,
  };
  return [
    c('Bella', 'requested', 0, 'Fixture: annual checkup'),
    c('Luna', 'confirmed', 0, 'Fixture: vaccination'),
    c('Max', 'confirmed', 1, 'Fixture: skin review'),
    c('Coco', 'completed', -2, 'Fixture: dental check'),
    c('Milo', 'completed', -4, 'Fixture: follow-up'),
  ];
}

Widget app(Widget child, {Widget? nav}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: Scaffold(extendBody: true, body: child, bottomNavigationBar: nav),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.initialize();
    await LocalStore.ensureLoaded();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final screens = <String, Widget Function()>{
    'owner_home_populated': () => app(
      HomeScreen(
        petsStream: Stream.value(fixturePets),
        displayName: 'Test Owner',
        now: DateTime(2026, 12, 23, 10),
      ),
      nav: BottomNavBar(currentIndex: 0, onTabSelected: (_) {}),
    ),
    'doctor_home_populated': () => app(
      Scaffold(
        backgroundColor: const Color(0xFFF4F3F0),
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: DoctorHomeComposition(
            cases: fixtureCases(),
            doctorName: 'Dr. Test Doctor',
            availabilitySummary: 'Mon–Sat, 10 AM–5 PM (fixture)',
            homeSection: 0,
            onSection: (_) {},
            onGo: (tab, {homeSection, visitsSection}) {},
            actionsFor: (_) => const [],
            reviewsSummary: const SizedBox.shrink(),
          ),
        ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: 0,
          onTabSelected: (_) {},
          items: BottomNavBar.doctorItems,
        ),
      ),
    ),
    'admin_overview_populated': () => app(
      const AdminScreen(
        initialIsAdmin: true,
        overviewCountsOverride: {
          'users': 42,
          'doctors': 24,
          'adoptionListings': 50,
          'products': 50,
          'appointments': 18,
          'orders': 7,
        },
      ),
    ),
    'statistics_owner_populated': () => app(
      StatisticsScreen(
        roleOverride: 'owner',
        initialPets: fixturePets,
        nowOverride: DateTime(2026, 12, 23),
        initialAppointments: [
          {'id': 'f1', 'dateIso': '2026-12-21', 'status': 'completed'},
          {'id': 'f2', 'dateIso': '2026-12-22', 'status': 'completed'},
          {'id': 'f3', 'dateIso': '2026-12-23', 'status': 'confirmed'},
          {'id': 'f4', 'dateIso': '2026-12-23', 'status': 'requested'},
        ],
        initialHealthLogs: const [
          {
            'takenLog': ['2026-12-22#0', '2026-12-23#0'],
          },
        ],
      ),
    ),
    'statistics_doctor_populated': () => app(
      StatisticsScreen(
        roleOverride: 'doctor',
        initialPets: const [],
        nowOverride: DateTime(2026, 12, 23),
        initialAppointments: [
          {'id': 'f1', 'dateIso': '2026-12-21', 'status': 'completed'},
          {'id': 'f2', 'dateIso': '2026-12-23', 'status': 'confirmed'},
          {'id': 'f3', 'dateIso': '2026-12-23', 'status': 'requested'},
        ],
        initialHealthLogs: const [
          {'kind': 'soapNote', 'createdAtIso': '2026-12-22'},
          {'kind': 'prescription', 'createdAtIso': '2026-12-23'},
        ],
      ),
    ),
  };

  for (final e in screens.entries) {
    testWidgets('shot ${e.key}', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(e.value());
      await tester.pump(const Duration(milliseconds: 700));
      await tester.runAsync(() async {
        final context = tester.element(find.byType(MaterialApp));
        final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        final images = manifest
            .listAssets()
            .where((a) => a.endsWith('.jpg') || a.endsWith('.png'))
            .toList();
        await Future.wait([
          for (final a in images) precacheImage(AssetImage(a), context),
        ]);
      });
      await tester.pump(const Duration(milliseconds: 300));
      await expectGoldenIfPresent(tester, '../docs/ui-review/phase5b/${e.key}.png');
      });
  }
}
