import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../widgets/bottom_nav_bar.dart';
import 'home_screen.dart';
import 'my_pets_screen.dart';
import 'check_screen.dart';
import 'pet_care_awareness_screen.dart';
import 'profile_screen.dart';

// MainShell manages the five main navigation tabs.
class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();

    // Select the tab requested by the route.
    _currentIndex = widget.initialIndex;
  }

  // Change the tab without changing the existing route/index contract.
  void _selectTab(int index) {
    if (_currentIndex == index) {
      return;
    }

    setState(() {
      _currentIndex = index;
    });
  }

  Widget _tabContent() {
    return IndexedStack(
      index: _currentIndex,
      children: [
        // 0 — Home
        HomeScreen(
          onViewAllPets: () {
            _selectTab(1);
          },
        ),

        // 1 — My Pets
        const MyPetsScreen(),

        // 2 — Health Check
        const CheckScreen(),

        // 3 — Learn
        const PetCareAwarenessScreen(),

        // 4 — Profile
        const ProfileScreen(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint;
          final content = _tabContent();

          if (!wide) {
            return content;
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TrailDock(
                currentIndex: _currentIndex,
                onTabSelected: _selectTab,
              ),
              Expanded(child: content),
            ],
          );
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          return constraints.maxWidth >= AppMetrics.wideBreakpoint
              ? const SizedBox.shrink()
              : BottomNavBar(
                  currentIndex: _currentIndex,
                  onTabSelected: _selectTab,
                );
        },
      ),
    );
  }
}
