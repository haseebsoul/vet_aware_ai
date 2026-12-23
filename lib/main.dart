import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'models/pet.dart';
import 'design_system/design_system.dart';
import 'screens/landing_screen.dart';
import 'screens/login_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/notification_settings_screen.dart';
import 'services/push_notification_service.dart';
import 'screens/profile_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/doctor_dashboard_screen.dart';
import 'screens/doctors_screen.dart';
import 'screens/store_screen.dart';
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
import 'theme/app_theme.dart';
import 'widgets/app_button.dart';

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

class VetAwareApp extends StatelessWidget {
  const VetAwareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VetThemeId>(
      valueListenable: AppPreferences.theme,
      builder: (context, themeId, _) => MaterialApp(
        title: 'VetAware AI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.themeForId(themeId),
        // Signed-out users land on the public landing page first.
        initialRoute: FirebaseAuthService.isSignedIn ? '/home' : '/landing',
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
    switch (settings.name) {
      case '/':
      case '/landing':
        page = FirebaseAuthService.isSignedIn
            ? MainShell(initialIndex: 0)
            : const LandingScreen();
      case '/welcome':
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
        page = const SignUpScreen();
      case '/profile':
        // Profile is pushed from the avatar, not a bottom-nav tab.
        page = FirebaseAuthService.isSignedIn
            ? const Scaffold(body: ProfileScreen())
            : const LoginScreen();
      case '/home':
      case '/pets':
      case '/discover':
      case '/health':
      case '/messages':
      case '/check': // legacy alias for Health
      case '/learn': // legacy alias for Discover
        if (!FirebaseAuthService.isSignedIn) {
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
        page = FirebaseAuthService.isSignedIn
            ? const GlobalSearchScreen()
            : const LoginScreen();
      case '/store':
      case '/cart':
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
        if (!FirebaseAuthService.isSignedIn) {
          page = const LoginScreen();
        } else {
          page = switch (settings.name) {
            '/store' => const StoreScreen(),
            '/cart' => const CartScreen(),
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
        if (!FirebaseAuthService.isSignedIn) {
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
        page = const _RouteErrorScreen(message: 'That page does not exist.');
    }
    return VetPageRoute<void>(settings: settings, builder: (_) => page);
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
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      FirebaseAuthService.isSignedIn ? '/home' : '/landing',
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
