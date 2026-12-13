import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'services/app_preferences.dart';
import 'services/firebase_auth_service.dart';
import 'theme/app_theme.dart';
import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/main_shell.dart';
import 'screens/pet_detail_screen.dart';
import 'models/pet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Wait for Firebase to restore a previous sign-in before selecting the first route.
  await FirebaseAuthService.authStateChanges.first;
  await AppPreferences.initialize();

  runApp(const VetAwareApp());
}

class VetAwareApp extends StatelessWidget {
  const VetAwareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VetAware AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute:
          FirebaseAuthService.isSignedIn ? '/home' : '/welcome',
      routes: {
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => _protectedRoute(const MainShell()),
        '/pets': (context) => _protectedRoute(const MainShell(initialIndex: 1)),
        '/check': (context) => _protectedRoute(const MainShell(initialIndex: 2)),
        '/learn': (context) => _protectedRoute(const MainShell(initialIndex: 3)),
        '/profile': (context) => _protectedRoute(const MainShell(initialIndex: 4)),
        '/pet-profile': (context) {
          if (!FirebaseAuthService.isSignedIn) return const LoginScreen();
          final pet = ModalRoute.of(context)!.settings.arguments as Pet;
          return PetProfileScreen(pet: pet);
        },
      },
    );
  }
}

Widget _protectedRoute(Widget destination) {
  return FirebaseAuthService.isSignedIn ? destination : const LoginScreen();
}
