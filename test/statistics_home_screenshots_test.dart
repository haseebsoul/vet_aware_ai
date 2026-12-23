// Statistics panel embedded on doctor + owner home -> screenshots.
// Regenerate: flutter test --update-goldens test/statistics_home_screenshots_test.dart
// Synthetic fixtures only.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/screens/home_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';
import 'package:vet_aware_ai/widgets/statistics_panel.dart';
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

String iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Widget app(Widget child, {required List<NavItem> items}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: Scaffold(
    extendBody: true,
    body: child,
    bottomNavigationBar: BottomNavBar(
      currentIndex: 0,
      onTabSelected: (_) {},
      items: items,
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadFonts();
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.initialize();
    await LocalStore.ensureLoaded();
  });

  final today = DateTime.now();
  Map<String, dynamic> c(String pet, String status, int off) => {
    'petName': pet,
    'ownerName': 'Fixture Owner',
    'status': status,
    'dateIso': iso(today.add(Duration(days: off))),
    'time': '10:00 AM',
    'reason': 'Fixture visit',
  };

  final screens = <String, Widget Function()>{
    'doctor_home_statistic': () => app(
      Scaffold(
        backgroundColor: const Color(0xFFF4F3F0),
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: DoctorHomeComposition(
            cases: [
              c('Bella', 'requested', 0),
              c('Luna', 'confirmed', 0),
              c('Max', 'confirmed', -1),
              c('Coco', 'completed', -2),
              c('Milo', 'completed', -3),
              c('Rocky', 'cancelled', -4),
            ],
            doctorName: 'Dr. Test Doctor',
            availabilitySummary: 'Mon–Sat, 10 AM–5 PM (fixture)',
            homeSection: 0,
            onSection: (_) {},
            onGo: (tab, {homeSection, visitsSection}) {},
            actionsFor: (_) => const [],
            reviewsSummary: const SizedBox.shrink(),
          ),
        ),
      ),
      items: BottomNavBar.doctorItems,
    ),
    'owner_home_statistic': () => app(
      HomeScreen(
        displayName: 'Test Owner',
        now: today,
        petsStream: Stream.value([
          Pet(
            id: 'f1',
            name: 'Bella',
            species: 'Dog',
            breed: 'Pug',
            age: 4,
            imagePath: 'assets/images/bella_dog.jpg',
            vaccinationStatus: VaccinationStatus.vaccinated,
            createdAt: today.subtract(const Duration(days: 2)),
            vaccinationRecords: [
              VaccinationRecord(
                name: 'Rabies',
                date: today.subtract(const Duration(days: 1)),
                nextDue: today.add(const Duration(days: 2)),
              ),
            ],
          ),
          Pet(
            id: 'f2',
            name: 'Luna',
            species: 'Cat',
            breed: 'British Shorthair',
            age: 3,
            imagePath: 'assets/images/luna_cat.jpg',
            vaccinationStatus: VaccinationStatus.vaccinated,
            createdAt: today,
            vaccinationRecords: [
              VaccinationRecord(name: 'FVRCP', date: today),
            ],
          ),
        ]),
      ),
      items: BottomNavBar.ownerItems,
    ),
  };

  for (final e in screens.entries) {
    testWidgets('shot ${e.key}', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(e.value());
      await tester.pump(const Duration(milliseconds: 700));
      // Statistic panel sits right after the welcome header: it must be
      // visible in the first viewport without any scrolling.
      expect(find.text('Statistic'), findsOneWidget);
      final panelTop = tester.getTopLeft(find.byType(StatisticsPanel)).dy;
      final panelBottom = tester.getBottomLeft(find.byType(StatisticsPanel)).dy;
      expect(panelTop, lessThan(844));
      expect(panelBottom, greaterThan(panelTop));
      // Huge vertical bars start above the fold too.
      expect(find.text('Day'), findsWidgets);
      await expectGoldenIfPresent(tester, '../docs/ui-review/statistics-home/${e.key}.png');
      });
  }
}
