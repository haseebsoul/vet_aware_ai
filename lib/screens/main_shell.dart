import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../widgets/app_navigation_rail.dart';
import '../widgets/bottom_nav_bar.dart';
import 'check_screen.dart';
import 'home_screen.dart';
import 'my_pets_screen.dart';
import 'pet_care_awareness_screen.dart';
import 'profile_screen.dart';

/// Owns the selected section for both compact and wide navigation layouts.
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
    _currentIndex = widget.initialIndex;
  }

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
    final pages = <Widget>[
      HomeScreen(
        onViewAllPets: () {
          _selectTab(1);
        },
      ),
      const MyPetsScreen(),
      const CheckScreen(),
      const PetCareAwarenessScreen(),
      const ProfileScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail =
            constraints.maxWidth >= AppMetrics.navigationRailBreakpoint;

        return Scaffold(
          body: Row(
            children: [
              if (useRail)
                AppNavigationRail(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: _selectTab,
                ),
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: pages,
                ),
              ),
            ],
          ),
          bottomNavigationBar: useRail
              ? null
              : BottomNavBar(
                  currentIndex: _currentIndex,
                  onTabSelected: _selectTab,
                ),
        );
      },
    );
  }
}
