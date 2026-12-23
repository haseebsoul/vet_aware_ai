import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'models/pet.dart';
import 'design_system/design_system.dart';
import 'screens/login_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/notification_settings_screen.dart';
import 'services/push_notification_service.dart';
import 'screens/profile_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/booking_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/doctor_dashboard_screen.dart';
import 'screens/doctors_screen.dart';
import 'screens/store_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/global_search_screen.dart';
import 'screens/sound_settings_screen.dart';
import 'screens/theme_settings_screen.dart';
import 'screens/main_shell.dart';
import 'screens/pet_detail_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/slice5_clinical.dart';
import 'screens/slice5_screens.dart';
import 'services/app_preferences.dart';
import 'services/firebase_auth_service.dart';
import 'services/local_store.dart';
import 'services/role_routing.dart';
import 'theme/app_theme.dart';
import 'widgets/app_button.dart';
import 'widgets/role_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Wait for Firebase to restore a previous sign-in before first route.
  await FirebaseAuthService.authStateChanges.first;
  await AppPreferences.initialize();
  // Load only the restored session's on-device cart/orders/
  // appointments (guest namespace when signed out).
  await LocalStore.loadForUser(FirebaseAuthService.uid);
  await PushNotificationService.initialize();
  runApp(const VetAwareApp());
}

/// Universal entry: `/` is the welcome screen with sign-in/register
/// choices. A fresh visitor sees it first even with a persisted
/// Firebase session (which only adds an explicit Continue choice) —
/// nobody is auto-entered into a dashboard. After an explicit
/// login/register/Continue in this session flow, [RoleGuard]
/// redirects the entry to the role home (owner `/home`, doctor
/// `/doctor-dashboard`, admin `/admin`), so refresh persistence and
/// account switching land in the right workspace. A directly
/// opened protected URL is guarded the same way.
class VetAwareApp extends StatefulWidget {
  /// Test seam: start at a specific route (direct-URL simulation).
  final String? initialRoute;

  /// Test seams: decide routing from a fixed session, or from a
  /// session stream (account-switch simulation), instead of
  /// Firebase. Both null in production.
  final GuardSession? guardSessionOverride;
  final Stream<GuardSession>? guardSessionChangesOverride;

  const VetAwareApp({
    super.key,
    this.initialRoute,
    this.guardSessionOverride,
    this.guardSessionChangesOverride,
  });

  @override
  State<VetAwareApp> createState() => _VetAwareAppState();
}

class _VetAwareAppState extends State<VetAwareApp> {
  ValueNotifier<GuardSession>? _sessionOverride;
  StreamSubscription<GuardSession>? _sessionSubscription;

  @override
  void initState() {
    super.initState();
    if (widget.guardSessionOverride != null ||
        widget.guardSessionChangesOverride != null) {
      _sessionOverride = ValueNotifier<GuardSession>(
        widget.guardSessionOverride ?? signedOutSession,
      );
      _sessionSubscription = widget.guardSessionChangesOverride?.listen(
        (session) => _sessionOverride!.value = session,
      );
    }
  }

  @override
  void dispose() {
    _sessionSubscription?.cancel();
    _sessionOverride?.dispose();
    super.dispose();
  }

  /// Effective signed-in state for building a route's page. The
  /// guard still makes the final show/redirect decision; this only
  /// keeps page construction consistent with the session (and with
  /// the test override, where Firebase has no user).
  bool get _isSignedIn =>
      _sessionOverride?.value.signedIn ?? FirebaseAuthService.isSignedIn;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VetThemeId>(
      valueListenable: AppPreferences.theme,
      builder: (context, themeId, _) => MaterialApp(
        title: 'VetAware AI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeForId(themeId),
        // No forced initial route in production: `/` (welcome) on a
        // fresh launch, or the deep-linked URL on refresh — the
        // guard then redirects by session/role either way.
        initialRoute: widget.initialRoute,
        navigatorObservers: [vetRouteObserver],
        onGenerateRoute: _onGenerateRoute,
        onUnknownRoute: (settings) => VetPageRoute<void>(
          settings: settings,
          builder: (_) =>
              const _RouteErrorScreen(message: 'That page does not exist.'),
        ),
      ),
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    Widget page;
    var knownRoute = true;
    switch (settings.name) {
      case '/':
      case '/welcome':
      case '/landing': // legacy entry alias → welcome
        page = const WelcomeScreen();
      case '/theme-settings':
        page = const ThemeSettingsScreen();
      case '/sound-settings':
        page = const SoundSettingsScreen();
      case '/notifications':
        page = const NotificationsScreen();
      case '/notification-settings':
        page = const NotificationSettingsScreen();
      case '/login':
        page = const LoginScreen();
      case '/signup':
        // Welcome-screen choice preselects owner/doctor. Any other
        // argument ('admin' included) falls back to owner: there is
        // no self-service admin registration.
        page = SignUpScreen(
          initialRole: UserRole.fromValue(
            RoleRouting.signupRoleValue(settings.arguments),
          ),
        );
      case '/profile':
        // Profile is pushed from the avatar, not a bottom-nav tab.
        page = _isSignedIn
            ? const Scaffold(body: ProfileScreen())
            : const LoginScreen();
      case '/home':
      case '/pets':
      case '/discover':
      case '/health':
      case '/messages':
      case '/check': // legacy alias for Health
      case '/learn': // legacy alias for Discover
        if (!_isSignedIn) {
          page = const LoginScreen();
        } else {
          final tab = switch (settings.name) {
            '/pets' => 1,
            '/discover' || '/learn' => 2,
            '/health' || '/check' => 3,
            '/messages' => 4,
            _ => (settings.arguments is int ? settings.arguments as int : 0),
          };
          page = MainShell(initialIndex: tab);
        }
      case '/search':
        page = _isSignedIn ? const GlobalSearchScreen() : const LoginScreen();
      case '/statistics':
        // Both roles; the screen itself counts only the signed-in
        // account's own records (owner or doctor view by role).
        page = _isSignedIn ? const StatisticsScreen() : const LoginScreen();
      case '/store':
      case '/cart':
      case '/orders':
      case '/appointments':
      case '/doctors':
      case '/doctor-dashboard':
      case '/admin':
      case '/care-tools':
      case '/medications':
      case '/family-sharing':
      case '/emergency-qr':
      case '/lost-found':
      case '/reviews':
      case '/doctor-tools':
      case '/clinic-workspace':
      case '/shelter-workspace':
      case '/vendor-workspace':
        if (!_isSignedIn) {
          page = const LoginScreen();
        } else {
          page = switch (settings.name) {
            '/store' => const StoreScreen(),
            '/cart' => const CartScreen(),
            '/orders' => const OrderHistoryScreen(),
            '/appointments' => const MyAppointmentsScreen(),
            '/doctors' => const DoctorsScreen(),
            '/doctor-dashboard' => const DoctorDashboardScreen(),
            '/care-tools' => const CareToolsScreen(),
            '/medications' => const MedicationTrackerScreen(),
            '/family-sharing' => const FamilySharingScreen(),
            '/emergency-qr' => const EmergencyQrScreen(),
            '/lost-found' => const LostFoundScreen(),
            '/reviews' => const ReviewsScreen(),
            '/doctor-tools' => const DoctorClinicalScreen(),
            '/clinic-workspace' => const RoleDashboardScreen(role: 'clinic'),
            '/shelter-workspace' => const RoleDashboardScreen(role: 'shelter'),
            '/vendor-workspace' => const RoleDashboardScreen(role: 'vendor'),
            _ => const AdminScreen(),
          };
        }
      case '/pet-profile':
        if (!_isSignedIn) {
          page = const LoginScreen();
        } else if (settings.arguments is PetDetailArgs) {
          final args = settings.arguments as PetDetailArgs;
          page = PetProfileScreen(
            pet: args.pet,
            allPets: args.allPets,
            heroTag: args.heroTag,
          );
        } else if (settings.arguments is Pet) {
          page = PetProfileScreen(pet: settings.arguments as Pet);
        } else {
          // Missing/wrong arguments must never crash the app.
          page = const _RouteErrorScreen(
            message: 'No pet was selected. Go back and choose a pet.',
          );
        }
      default:
        knownRoute = false;
        page = const _RouteErrorScreen(message: 'That page does not exist.');
    }
    // Every known route is session/role guarded: signed-out users
    // are redirected to the welcome screen, signed-in users at the
    // entry routes to their role home, and a dashboard opened by
    // the wrong role to that account's own home — in each case
    // without rendering the protected page.
    final guarded = knownRoute
        ? RoleGuard(
            route: settings.name ?? RoleRouting.welcomeRoute,
            sessionListenable: _sessionOverride,
            child: page,
          )
        : page;
    return VetPageRoute<void>(settings: settings, builder: (_) => guarded);
  }
}

class _RouteErrorScreen extends StatelessWidget {
  final String message;
  const _RouteErrorScreen({required this.message});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('VetAware AI')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.pets_rounded, size: 56, color: context.accentDeep),
              const SizedBox(height: 18),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Go back',
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    // Root is the universal entry: welcome when
                    // signed out, role home when signed in.
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      RoleRouting.welcomeRoute,
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
