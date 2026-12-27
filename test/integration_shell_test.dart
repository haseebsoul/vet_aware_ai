// Integration: role-based shell + Explore entry points are reachable.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/screens/discover_screen.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/screens/health_screen.dart';
import 'package:vet_aware_ai/screens/main_shell.dart';
import 'package:vet_aware_ai/screens/profile_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

Widget app(Widget child) =>
    MaterialApp(theme: AppTheme.lightTheme, home: child);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.initialize();
    await LocalStore.ensureLoaded();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('doctor role gets DoctorDashboard shell', (tester) async {
    await tester.pumpWidget(app(const MainShell(roleOverride: 'doctor')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(DoctorDashboardScreen), findsOneWidget);
  });

  testWidgets('owner shell has Discover + Health tabs', (tester) async {
    await tester.pumpWidget(app(const MainShell(roleOverride: 'owner')));
    await tester.pump(const Duration(milliseconds: 500));
    // Tabs live in an IndexedStack (offstage until selected); Home/MyPets
    // streams need Firebase, absent in widget tests, so drain those.
    while (tester.takeException() != null) {}
    expect(find.byType(DiscoverScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(HealthScreen, skipOffstage: false), findsOneWidget);
    expect(find.text('Discover'), findsWidgets);
    expect(find.text('Health'), findsWidgets);
  });

  testWidgets('Discover exposes Store/Doctors/Cart entry points', (
    tester,
  ) async {
    await tester.pumpWidget(app(const DiscoverScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Doctors'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
  });

  testWidgets('Profile Explore section links Store/Doctors/Cart', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        const Scaffold(
          body: ProfileScreen(displayName: 'Haseeb', email: 'h@example.com'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Explore', skipOffstage: false), findsOneWidget);
    expect(find.text('Store', skipOffstage: false), findsOneWidget);
    expect(find.text('Doctors & vets', skipOffstage: false), findsOneWidget);
    expect(find.text('Cart', skipOffstage: false), findsOneWidget);
  });
}
