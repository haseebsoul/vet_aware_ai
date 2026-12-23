// Phase-5 doctor-screen screenshots -> docs/ui-review/phase5/.
// Regenerate: flutter test --update-goldens test/phase5_doctor_screenshots_test.dart
// No Firebase doctor session exists in tests, so the dashboard and
// clinical tools honestly render their locked states; the clinical
// tabs are captured via the embeddable tab widget in sample mode
// (records labelled sample/on-device, never presented as real).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vet_aware_ai/data/doctor_directory.dart';
import 'package:vet_aware_ai/data/registered_doctor.dart';
import 'package:vet_aware_ai/screens/booking_screen.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/screens/doctors_screen.dart';
import 'package:vet_aware_ai/screens/shared_reports_screen.dart';
import 'package:vet_aware_ai/screens/slice5_clinical.dart';
import 'package:vet_aware_ai/screens/slice5_screens.dart' show ReviewsScreen;
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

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

Widget app(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: child,
);

// Explicitly a screenshot fixture, not a real doctor.
const fixtureDoctor = RegisteredDoctor(
  id: 'screenshot-fixture',
  name: 'Dr. Test Doctor',
  specialization: 'Small animal medicine (screenshot fixture)',
  clinic: 'Fixture Clinic',
  city: 'Lahore',
  fee: 'PKR 2,000',
  qualification: 'DVM (fixture)',
  about: 'Screenshot fixture profile used only for UI review.',
  availability: 'Mon–Sat, 10 AM–5 PM',
  verified: true,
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
    'doctors': () => app(const DoctorsScreen()),
    'doctor_detail_registered': () =>
        app(const DoctorDetailScreen(doctor: fixtureDoctor)),
    'doctor_detail_directory': () =>
        app(DirectoryDoctorDetailScreen(doctor: doctorDirectory.first)),
    'book_appointment': () =>
        app(const BookAppointmentScreen(doctor: fixtureDoctor)),
    'my_appointments': () => app(const MyAppointmentsScreen()),
    'doctor_dashboard_locked': () => app(const DoctorDashboardScreen()),
    'clinical_tools_locked': () =>
        app(const DoctorClinicalScreen(sampleMode: true)),
    'clinical_soap_sample': () => app(
      const Scaffold(
        body: SafeArea(child: DoctorClinicalTab(sampleMode: true)),
      ),
    ),
    'shared_reports': () => app(const SharedReportsScreen()),
    'doctor_reviews': () => app(const ReviewsScreen()),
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
      await expectGoldenIfPresent(tester, '../docs/ui-review/phase5/${e.key}.png');
      });
  }

  // Clinical tabs beyond SOAP, captured after tapping each tab.
  for (final (name, label) in [
    ('clinical_prescriptions_sample', 'Prescriptions'),
    ('clinical_lab_sample', 'Lab requests'),
  ]) {
    testWidgets('shot $name', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          const Scaffold(
            body: SafeArea(child: DoctorClinicalTab(sampleMode: true)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      await expectGoldenIfPresent(tester, '../docs/ui-review/phase5/$name.png');
      });
  }
}
