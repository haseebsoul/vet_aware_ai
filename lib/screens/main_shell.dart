import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'my_pets_screen.dart';
import 'health_check_screen.dart';
import 'pet_care_awareness_screen.dart';
import 'profile_screen.dart';
import '../widgets/bottom_nav_bar.dart';

// MainShell manages the five main navigation tabs.
class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;
  final _bottomNavKey = GlobalKey<BottomNavBarState>();

  @override
  void initState() {
    super.initState();

    // Select the tab requested by the route.
    _currentIndex = widget.initialIndex;
  }

  // Change the selected tab.
  void _selectTab(int index) {
    if (_currentIndex == index) {
      return;
    }

    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      // Keep the authenticated shell as the root route. Back from any tab
      // returns to Home rather than popping the shell to a signed-out page.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) _selectTab(0);
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final rail = constraints.maxWidth >= 840;
            final stack = IndexedStack(
              index: _currentIndex,
              children: [
                // 0 — Home
                HomeScreen(
                  onViewAllPets: () => _selectTab(1),
                  onPets: () => _selectTab(1),
                  onFindVet: () => Navigator.pushNamed(context, '/find-vet'),
                  onAppointments: () =>
                      Navigator.pushNamed(context, '/appointments'),
                  onReminders: () => Navigator.pushNamed(context, '/reminders'),
                  onQuickActions: () => _bottomNavKey.currentState?.showBloom(),
                ),

                // 1 — My Pets
                const MyPetsScreen(),

                // 2 — Health Check
                HealthCheckScreen(onBack: () => _selectTab(0)),

                // 3 — Learn
                const PetCareAwarenessScreen(),

                // 4 — Profile
                const ProfileScreen(),
              ],
            );
            if (!rail) return stack;
            return Row(
              children: [
                BottomNavBar(
                  key: _bottomNavKey,
                  currentIndex: _currentIndex,
                  onTabSelected: _selectTab,
                  isRail: true,
                  onPets: () => _selectTab(1),
                  onFindVet: () => Navigator.pushNamed(context, '/find-vet'),
                  onAppointments: () =>
                      Navigator.pushNamed(context, '/appointments'),
                  onReminders: () => Navigator.pushNamed(context, '/reminders'),
                ),
                Expanded(child: stack),
              ],
            );
          },
        ),

        // One shared navigation bar for these five screens.
        bottomNavigationBar: MediaQuery.sizeOf(context).width >= 840
            ? null
            : BottomNavBar(
                key: _bottomNavKey,
                currentIndex: _currentIndex,
                onTabSelected: _selectTab,
                onPets: () => _selectTab(1),
                onFindVet: () => Navigator.pushNamed(context, '/find-vet'),
                onAppointments: () =>
                    Navigator.pushNamed(context, '/appointments'),
                onReminders: () => Navigator.pushNamed(context, '/reminders'),
              ),
      ),
    );
  }
}
