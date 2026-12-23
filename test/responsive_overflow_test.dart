// Phase 3 responsive audit: main screens must not overflow at a narrow
// 320x568 viewport with 1.3x text scaling (large-text accessibility).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/discover_screen.dart';
import 'package:vet_aware_ai/screens/doctors_screen.dart';
import 'package:vet_aware_ai/screens/health_screen.dart';
import 'package:vet_aware_ai/screens/home_screen.dart';
import 'package:vet_aware_ai/screens/landing_screen.dart';
import 'package:vet_aware_ai/screens/login_screen.dart';
import 'package:vet_aware_ai/screens/messages_screen.dart';
import 'package:vet_aware_ai/screens/my_pets_screen.dart';
import 'package:vet_aware_ai/screens/notifications_screen.dart';
import 'package:vet_aware_ai/screens/profile_screen.dart';
import 'package:vet_aware_ai/screens/sign_up_screen.dart';
import 'package:vet_aware_ai/screens/store_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';
import 'package:vet_aware_ai/widgets/bottom_nav_bar.dart';

const _pets = [
  Pet(
    id: '1',
    name: 'Bella',
    species: 'Dog',
    breed: 'Pug',
    age: 4,
    gender: 'Female',
    weightKg: 8.5,
    imagePath: 'assets/images/bella_dog.jpg',
    isFavourite: true,
    vaccinationStatus: VaccinationStatus.vaccinated,
  ),
];

Widget _app(Widget child, {bool nav = false, int tab = 0}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: true,
      textScaler: const TextScaler.linear(1.3),
    ),
    child: child!,
  ),
  home: Scaffold(
    extendBody: true,
    body: child,
    bottomNavigationBar: nav
        ? BottomNavBar(currentIndex: tab, onTabSelected: (_) {})
        : null,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Real Manrope metrics, like the golden screenshot test.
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
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.initialize();
    await LocalStore.ensureLoaded();
  });

  final screens = <String, Widget Function()>{
    'landing': () => _app(const LandingScreen()),
    'login': () => _app(const LoginScreen()),
    'signup': () => _app(const SignUpScreen()),
    'home': () => _app(
      HomeScreen(
        petsStream: Stream.value(_pets),
        displayName: 'Haseeb',
        now: DateTime(2026, 12, 21, 19),
      ),
      nav: true,
    ),
    'my_pets': () =>
        _app(MyPetsScreen(petsStream: Stream.value(_pets)), nav: true, tab: 1),
    'discover': () => _app(const DiscoverScreen(), nav: true, tab: 2),
    'health': () =>
        _app(const HealthScreen(initialPets: _pets), nav: true, tab: 3),
    'messages': () => _app(const MessagesScreen(), nav: true, tab: 4),
    'profile': () => _app(
      const ProfileScreen(displayName: 'Haseeb', email: 'haseeb@example.com'),
    ),
    'doctors': () => _app(const DoctorsScreen()),
    'store': () => _app(const StoreScreen()),
    'notifications': () => _app(const NotificationsScreen()),
  };

  for (final e in screens.entries) {
    testWidgets('no overflow at 320px/1.3x text: ${e.key}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(e.value());
      await tester.pump(const Duration(milliseconds: 700));
      final ex = tester.takeException();
      if (ex is FlutterError) debugPrint(ex.toStringDeep());
      expect(ex, isNull, reason: '${e.key} overflowed');
    });
  }
}
