import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

import 'screens/welcome_screen.dart';
import 'screens/login_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/main_shell.dart';
import 'screens/pet_detail_screen.dart';
import 'models/pet.dart';
import 'services/local_auth_service.dart';

void main() {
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

      // The app still starts on the welcome screen.
      initialRoute: '/welcome',

      routes: {
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),

        // Main application tabs.
        '/home': (context) => _protectedRoute(const MainShell()),
        '/pets': (context) => _protectedRoute(const MainShell(initialIndex: 1)),
        '/check': (context) => _protectedRoute(const MainShell(initialIndex: 2)),
        '/learn': (context) => _protectedRoute(const MainShell(initialIndex: 3)),
        '/profile': (context) => _protectedRoute(const MainShell(initialIndex: 4)),

        // Pet Profile is protected as well as the five main sections.
        '/pet-profile': (context) {
          if (!LocalAuthService.isAuthenticated) return const LoginScreen();
          final pet = ModalRoute.of(context)!.settings.arguments as Pet;
          return PetProfileScreen(pet: pet);
        },
      },
    );
  }
}
// Keep all main application routes behind the same session check.
Widget _protectedRoute(Widget destination) {
  return LocalAuthService.isAuthenticated ? destination : const LoginScreen();
}
