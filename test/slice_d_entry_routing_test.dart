// Slice D: universal entry — welcome at `/` with sign-in/register
// choices. A fresh visitor sees it first even with a persisted
// session (explicit Continue/login required, no auto-enter into a
// dashboard); after that explicit choice, refresh persistence and
// role-aware redirect apply for owner/doctor/admin. Registration
// is owner/doctor only (no self-admin); direct dashboard URLs are
// guarded.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vet_aware_ai/main.dart';
import 'package:vet_aware_ai/screens/admin_screen.dart';
import 'package:vet_aware_ai/screens/doctor_dashboard_screen.dart';
import 'package:vet_aware_ai/screens/login_screen.dart';
import 'package:vet_aware_ai/screens/main_shell.dart';
import 'package:vet_aware_ai/screens/sign_up_screen.dart';
import 'package:vet_aware_ai/screens/welcome_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/entry_session.dart';
import 'package:vet_aware_ai/services/firebase_auth_service.dart';
import 'package:vet_aware_ai/services/local_store.dart';
import 'package:vet_aware_ai/services/role_routing.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';
import 'package:vet_aware_ai/widgets/role_guard.dart';

/// [entered] = explicit login/register/Continue already done in
/// this session flow. Fresh-visitor tests pass `entered: false` to
/// model a merely persisted Firebase session.
GuardSession _session(String? role, {bool entered = true}) => role == null
    ? signedOutSession
    : (
        signedIn: true,
        role: role,
        entered: entered,
        label: switch (role) {
          'doctor' => 'Dr Test',
          'admin' => 'Admin User',
          _ => 'Ayesha',
        },
      );

Future<void> _pumpApp(
  WidgetTester tester, {
  String? initialRoute,
  GuardSession? session,
  Stream<GuardSession>? sessionChanges,
}) async {
  await tester.pumpWidget(
    VetAwareApp(
      initialRoute: initialRoute,
      guardSessionOverride: session,
      guardSessionChangesOverride: sessionChanges,
    ),
  );
  // Guard redirects are post-frame; give them (and the destination
  // screen's first async work) time to run without pumpAndSettle,
  // which owner-tab streams/shimmers would never satisfy.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
  // Owner tabs open Firestore streams, absent in widget tests.
  while (tester.takeException() != null) {}
}

/// After a session switch the guard redirects post-frame and the
/// new route animates in; several frames are needed for the
/// transition (and the old route's removal) to complete.
Future<void> _settleSwitch(WidgetTester tester) async {
  await tester.pump();
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
  } catch (_) {
    // Owner tabs keep timers/shimmers alive; settle is best-effort.
  }
  while (tester.takeException() != null) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.initialize();
    await LocalStore.ensureLoaded();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    EntrySession.resetForTest(); // every test is a fresh visitor
  });

  group('RoleRouting (pure decisions)', () {
    test('role homes: owner/doctor/admin, legacy falls back to owner', () {
      expect(RoleRouting.homeRouteForRole('owner'), '/home');
      expect(RoleRouting.homeRouteForRole('doctor'), '/doctor-dashboard');
      expect(RoleRouting.homeRouteForRole('admin'), '/admin');
      expect(RoleRouting.homeRouteForRole('clinic'), '/clinic-workspace');
      expect(RoleRouting.homeRouteForRole(null), '/home');
      expect(RoleRouting.homeRouteForRole('nonsense'), '/home');
    });

    test('no self-admin: registration roles are owner/doctor only', () {
      expect(RoleRouting.signupRoleValue('owner'), 'owner');
      expect(RoleRouting.signupRoleValue('doctor'), 'doctor');
      expect(RoleRouting.signupRoleValue('admin'), isNull);
      expect(RoleRouting.signupRoleValue(null), isNull);
      expect(RoleRouting.signupRoleValue(42), isNull);
      expect(UserRole.values.map((r) => r.value), ['owner', 'doctor']);
      expect(UserRole.fromValue('admin'), UserRole.owner);
    });

    test('signed-out: public routes open, everything else → welcome', () {
      for (final route in ['/', '/welcome', '/landing', '/login', '/signup']) {
        expect(
          RoleRouting.redirectFor(route: route, signedIn: false),
          isNull,
          reason: route,
        );
      }
      for (final route in [
        '/home',
        '/pets',
        '/profile',
        '/doctor-dashboard',
        '/doctor-tools',
        '/admin',
        '/clinic-workspace',
        '/store',
        '/notifications',
      ]) {
        expect(
          RoleRouting.redirectFor(route: route, signedIn: false),
          '/',
          reason: route,
        );
      }
    });

    test('fresh visitor: restored session still sees welcome first', () {
      // No explicit login/continue in this session flow yet: entry
      // routes show the welcome screen and protected routes (direct
      // dashboard URLs included) redirect to it, for every role.
      for (final role in ['owner', 'doctor', 'admin']) {
        for (final route in ['/', '/welcome', '/landing']) {
          expect(
            RoleRouting.redirectFor(route: route, signedIn: true, role: role),
            isNull,
            reason: '$role $route',
          );
        }
        for (final route in [
          '/home',
          '/doctor-dashboard',
          '/admin',
          '/profile',
        ]) {
          expect(
            RoleRouting.redirectFor(route: route, signedIn: true, role: role),
            '/',
            reason: '$role $route',
          );
        }
      }
    });

    test('after explicit entry, entry routes redirect to role home', () {
      for (final route in ['/', '/welcome', '/landing']) {
        expect(
          RoleRouting.redirectFor(
            route: route,
            signedIn: true,
            role: 'owner',
            explicitEntry: true,
          ),
          '/home',
        );
        expect(
          RoleRouting.redirectFor(
            route: route,
            signedIn: true,
            role: 'doctor',
            explicitEntry: true,
          ),
          '/doctor-dashboard',
        );
        expect(
          RoleRouting.redirectFor(
            route: route,
            signedIn: true,
            role: 'admin',
            explicitEntry: true,
          ),
          '/admin',
        );
      }
      // Login/signup stay reachable for account switching.
      for (final route in ['/login', '/signup']) {
        expect(
          RoleRouting.redirectFor(route: route, signedIn: true, role: 'doctor'),
          isNull,
        );
      }
    });

    test('dashboards are locked to their role', () {
      String? redirect(String route, String role) => RoleRouting.redirectFor(
        route: route,
        signedIn: true,
        role: role,
        explicitEntry: true,
      );

      expect(redirect('/admin', 'admin'), isNull);
      expect(redirect('/admin', 'owner'), '/home');
      expect(redirect('/admin', 'doctor'), '/doctor-dashboard');

      expect(redirect('/doctor-dashboard', 'doctor'), isNull);
      expect(redirect('/doctor-tools', 'doctor'), isNull);
      expect(redirect('/doctor-dashboard', 'owner'), '/home');
      expect(redirect('/doctor-dashboard', 'admin'), '/admin');
      expect(redirect('/doctor-tools', 'owner'), '/home');

      expect(redirect('/clinic-workspace', 'clinic'), isNull);
      expect(redirect('/clinic-workspace', 'admin'), isNull);
      expect(redirect('/clinic-workspace', 'owner'), '/home');
      expect(redirect('/shelter-workspace', 'doctor'), '/doctor-dashboard');
      expect(redirect('/admin', 'clinic'), '/clinic-workspace');

      // Shared signed-in areas stay open to every role.
      for (final role in ['owner', 'doctor', 'admin']) {
        expect(redirect('/home', role), isNull);
        expect(redirect('/profile', role), isNull);
        expect(redirect('/doctors', role), isNull);
      }
      // Unknown routes show the error screen, never a redirect loop.
      expect(redirect('/does-not-exist', 'owner'), isNull);
      expect(
        RoleRouting.redirectFor(route: '/does-not-exist', signedIn: false),
        isNull,
      );
    });
  });

  group('welcome entry (signed out)', () {
    testWidgets('root shows welcome with owner/doctor choices, no admin', (
      tester,
    ) async {
      await _pumpApp(tester, session: _session(null));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('Pet owner'), findsOneWidget);
      expect(find.text('Doctor'), findsOneWidget);
      expect(find.text('I already have an account'), findsOneWidget);
      expect(find.textContaining('Admin'), findsNothing);
      expect(find.textContaining('admin'), findsNothing);
    });

    testWidgets('doctor choice opens sign-up preselected as doctor', (
      tester,
    ) async {
      await _pumpApp(tester, session: _session(null));
      await tester.ensureVisible(find.text('Doctor'));
      await tester.pump();
      await tester.tap(find.text('Doctor'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(
        tester.widget<SignUpScreen>(find.byType(SignUpScreen)).initialRole,
        UserRole.doctor,
      );
      expect(find.textContaining('Admin'), findsNothing);
    });

    testWidgets('owner choice opens sign-up preselected as owner', (
      tester,
    ) async {
      await _pumpApp(tester, session: _session(null));
      await tester.ensureVisible(find.text('Pet owner'));
      await tester.pump();
      await tester.tap(find.text('Pet owner'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(
        tester.widget<SignUpScreen>(find.byType(SignUpScreen)).initialRole,
        UserRole.owner,
      );
    });
  });

  group('fresh visitor with restored session sees entry first', () {
    // Owner complaint regression: opening the universal link must
    // not drop straight into a persisted doctor (or any) session.
    for (final (role, continueLabel) in [
      ('owner', 'Continue as Pet owner'),
      ('doctor', 'Continue as Doctor'),
      ('admin', 'Continue as Admin'),
    ]) {
      testWidgets('$role: welcome + Continue, no auto-enter', (tester) async {
        await _pumpApp(tester, session: _session(role, entered: false));
        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(find.text(continueLabel), findsOneWidget);
        expect(find.text('Pet owner'), findsOneWidget);
        expect(find.text('I already have an account'), findsOneWidget);
        expect(find.byType(MainShell), findsNothing);
        expect(find.byType(DoctorDashboardScreen), findsNothing);
        expect(find.byType(AdminScreen), findsNothing);
      });
    }

    testWidgets('doctor Continue enters doctor dashboard', (tester) async {
      await _pumpApp(tester, session: _session('doctor', entered: false));
      await tester.ensureVisible(find.text('Continue as Doctor'));
      await tester.pump();
      await tester.tap(find.text('Continue as Doctor'));
      await _settleSwitch(tester);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
    });

    testWidgets('owner Continue enters owner shell', (tester) async {
      await _pumpApp(tester, session: _session('owner', entered: false));
      await tester.ensureVisible(find.text('Continue as Pet owner'));
      await tester.pump();
      await tester.tap(find.text('Continue as Pet owner'));
      await _settleSwitch(tester);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
    });

    testWidgets('admin Continue enters admin dashboard', (tester) async {
      await _pumpApp(tester, session: _session('admin', entered: false));
      await tester.ensureVisible(find.text('Continue as Admin'));
      await tester.pump();
      await tester.tap(find.text('Continue as Admin'));
      await _settleSwitch(tester);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(AdminScreen), findsOneWidget);
    });

    testWidgets('fresh direct dashboard URL goes to entry, then Continue '
        'lands on that dashboard', (tester) async {
      await _pumpApp(
        tester,
        initialRoute: '/doctor-dashboard',
        session: _session('doctor', entered: false),
      );
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(DoctorDashboardScreen), findsNothing);

      await tester.ensureVisible(find.text('Continue as Doctor'));
      await tester.pump();
      await tester.tap(find.text('Continue as Doctor'));
      await _settleSwitch(tester);
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
    });

    testWidgets('refresh after Continue auto-enters (same session flow)', (
      tester,
    ) async {
      await _pumpApp(tester, session: _session('doctor', entered: false));
      await tester.ensureVisible(find.text('Continue as Doctor'));
      await tester.pump();
      await tester.tap(find.text('Continue as Doctor'));
      await _settleSwitch(tester);
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);

      // Simulate refresh: brand-new app instance, session snapshot
      // again "not entered", but the explicit-entry flag recorded
      // by Continue persists for this session flow.
      await tester.pumpWidget(const SizedBox());
      await _pumpApp(tester, session: _session('doctor', entered: false));
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
    });
  });

  group('explicitly entered session at root lands by role', () {
    testWidgets('owner → owner shell', (tester) async {
      await _pumpApp(tester, session: _session('owner'));
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(DoctorDashboardScreen), findsNothing);
      expect(find.byType(AdminScreen), findsNothing);
    });

    testWidgets('doctor → doctor dashboard', (tester) async {
      await _pumpApp(tester, session: _session('doctor'));
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(MainShell), findsNothing);
      expect(find.byType(AdminScreen), findsNothing);
    });

    testWidgets('admin → admin dashboard', (tester) async {
      await _pumpApp(tester, session: _session('admin'));
      expect(find.byType(AdminScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(MainShell), findsNothing);
      expect(find.byType(DoctorDashboardScreen), findsNothing);
    });
  });

  group('direct dashboard URLs are guarded', () {
    testWidgets('owner opening /admin is redirected home', (tester) async {
      await _pumpApp(
        tester,
        initialRoute: '/admin',
        session: _session('owner'),
      );
      expect(find.byType(AdminScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
    });

    testWidgets('owner opening /doctor-dashboard is redirected home', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        initialRoute: '/doctor-dashboard',
        session: _session('owner'),
      );
      expect(find.byType(DoctorDashboardScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
    });

    testWidgets('doctor opening /admin goes to doctor dashboard', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        initialRoute: '/admin',
        session: _session('doctor'),
      );
      expect(find.byType(AdminScreen), findsNothing);
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
    });

    testWidgets('admin opening /doctor-dashboard goes to admin', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        initialRoute: '/doctor-dashboard',
        session: _session('admin'),
      );
      expect(find.byType(DoctorDashboardScreen), findsNothing);
      expect(find.byType(AdminScreen), findsOneWidget);
    });

    testWidgets('signed-out dashboard URLs go to welcome', (tester) async {
      for (final route in ['/admin', '/doctor-dashboard', '/home']) {
        await _pumpApp(tester, initialRoute: route, session: _session(null));
        expect(find.byType(WelcomeScreen), findsOneWidget, reason: route);
        expect(find.byType(AdminScreen), findsNothing, reason: route);
        expect(find.byType(DoctorDashboardScreen), findsNothing, reason: route);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('matching role may open its dashboard directly', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        initialRoute: '/doctor-dashboard',
        session: _session('doctor'),
      );
      expect(find.byType(DoctorDashboardScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await _pumpApp(
        tester,
        initialRoute: '/admin',
        session: _session('admin'),
      );
      expect(find.byType(AdminScreen), findsOneWidget);
    });
  });

  testWidgets('account switching re-routes the visible screen', (tester) async {
    final sessions = StreamController<GuardSession>.broadcast();
    addTearDown(sessions.close);
    await _pumpApp(
      tester,
      initialRoute: '/doctor-dashboard',
      session: _session('doctor'),
      sessionChanges: sessions.stream,
    );
    expect(find.byType(DoctorDashboardScreen), findsOneWidget);

    // Switch to an owner account while the doctor dashboard is open:
    // it must not stay visible for the new account.
    sessions.add(_session('owner'));
    await _settleSwitch(tester);
    expect(find.byType(DoctorDashboardScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);

    // Sign out: protected shell is replaced by the welcome entry.
    sessions.add(_session(null));
    await _settleSwitch(tester);
    expect(find.byType(MainShell), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    // Sign in as admin from the entry: straight to admin dashboard.
    sessions.add(_session('admin'));
    await _settleSwitch(tester);
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(AdminScreen), findsOneWidget);
  });

  group('auth handlers land by role', () {
    Widget harness(Widget home) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: home,
      routes: {
        '/home': (_) => const Scaffold(body: Text('OWNER HOME')),
        '/doctor-dashboard': (_) =>
            const Scaffold(body: Text('DOCTOR DASHBOARD')),
        '/admin': (_) => const Scaffold(body: Text('ADMIN DASHBOARD')),
      },
    );

    testWidgets('login as doctor lands on doctor dashboard', (tester) async {
      await tester.pumpWidget(
        harness(
          LoginScreen(
            onSignIn: (_, _) async {},
            resolveRole: () async => 'doctor',
          ),
        ),
      );
      await tester.pump();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'doctor@example.com');
      await tester.enterText(fields.at(1), 'StrongPass123');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('DOCTOR DASHBOARD'), findsOneWidget);
      expect(find.text('OWNER HOME'), findsNothing);
    });

    testWidgets('login as admin lands on admin dashboard', (tester) async {
      await tester.pumpWidget(
        harness(
          LoginScreen(
            onSignIn: (_, _) async {},
            resolveRole: () async => 'admin',
          ),
        ),
      );
      await tester.pump();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'admin@example.com');
      await tester.enterText(fields.at(1), 'StrongPass123');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('ADMIN DASHBOARD'), findsOneWidget);
    });

    testWidgets('doctor sign-up lands on doctor dashboard', (tester) async {
      UserRole? createdRole;
      await tester.pumpWidget(
        harness(
          SignUpScreen(
            initialRole: UserRole.doctor,
            onSignUp: (_, _, _, role) async => createdRole = role,
          ),
        ),
      );
      await tester.pump();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Dr Test');
      await tester.enterText(fields.at(1), 'doctor@example.com');
      await tester.enterText(fields.at(2), 'StrongPass123');
      await tester.enterText(fields.at(3), 'StrongPass123');
      await tester.ensureVisible(find.text('Sign Up'));
      await tester.tap(find.text('Sign Up'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(createdRole, UserRole.doctor);
      expect(find.text('DOCTOR DASHBOARD'), findsOneWidget);
    });
  });
}
