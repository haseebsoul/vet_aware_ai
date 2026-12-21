import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../widgets/bottom_nav_bar.dart';
import 'doctor_dashboard_screen.dart';
import 'health_screen.dart';
import 'home_screen.dart';
import 'my_pets_screen.dart';
import 'discover_screen.dart';
import 'messages_screen.dart';

/// Tab selection shared with pushed screens (pet detail, add pet) so their
/// bottom nav can pop back to this shell and select the right tab instead
/// of stacking a second shell.
class ShellNavigation {
  ShellNavigation._();
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);
  static bool shellInStack = false;

  static void goToTab(BuildContext context, int index) {
    tab.value = index;
    if (shellInStack) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (route) => false, arguments: index);
    }
  }
}

/// Role-based shell: doctors land in their DoctorDashboard workspace;
/// owners (and admins, who reach /admin from Profile) get the owner tabs
/// Home / My Pets / Discover / Health / Messages.
class MainShell extends StatefulWidget {
  final int initialIndex;

  /// Test seam: force a role instead of reading Firestore.
  final String? roleOverride;
  const MainShell({super.key, this.initialIndex = 0, this.roleOverride});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  String? _role;

  @override
  void initState() {
    super.initState();
    ShellNavigation.shellInStack = true;
    ShellNavigation.tab.value = widget.initialIndex.clamp(0, 4);
    _role = widget.roleOverride;
    if (_role == null) {
      FirebaseAuthService.fetchRoleValue().then((role) {
        if (mounted) setState(() => _role = role);
      });
    }
  }

  @override
  void dispose() {
    ShellNavigation.shellInStack = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Signed-in users wait for the role read so doctors never flash the
    // owner shell; signed-out/test contexts default to owner tabs.
    if (_role == null && FirebaseAuthService.isSignedIn) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_role == 'doctor') {
      return const DoctorDashboardScreen();
    }
    return ValueListenableBuilder<int>(
      valueListenable: ShellNavigation.tab,
      builder: (context, index, _) {
        final current = index.clamp(0, 4);
        return Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: current,
            // Owner tabs: Home/My Pets/Discover/Health/Messages.
            // Profile opens from the avatar (route '/profile'), not a tab.
            children: [
              HomeScreen(onSelectTab: (i) => ShellNavigation.tab.value = i),
              const MyPetsScreen(),
              const DiscoverScreen(),
              const HealthScreen(),
              const MessagesScreen(),
            ],
          ),
          bottomNavigationBar: BottomNavBar(
            currentIndex: current,
            onTabSelected: (i) => ShellNavigation.tab.value = i,
          ),
        );
      },
    );
  }
}
