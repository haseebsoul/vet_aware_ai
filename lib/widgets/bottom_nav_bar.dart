import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Five-tab navigation for compact layouts.
///
/// currentIndex and activeIndex are both retained for existing call sites.
/// MainShell supplies onTabSelected; older standalone screens still use the
/// original named-route fallback.
class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabSelected;

  const BottomNavBar({
    super.key,
    int? currentIndex,
    int? activeIndex,
    this.onTabSelected,
  }) : currentIndex = currentIndex ?? activeIndex ?? 0;

  static const List<String> _routes = [
    '/home',
    '/pets',
    '/check',
    '/learn',
    '/profile',
  ];

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_rounded),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.pets_rounded),
      selectedIcon: Icon(Icons.pets_rounded),
      label: 'Pets',
    ),
    NavigationDestination(
      icon: Icon(Icons.medical_services_rounded),
      selectedIcon: Icon(Icons.medical_services_rounded),
      label: 'Check',
    ),
    NavigationDestination(
      icon: Icon(Icons.menu_book_rounded),
      selectedIcon: Icon(Icons.menu_book_rounded),
      label: 'Learn',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profile',
    ),
  ];

  void _handleTap(BuildContext context, int index) {
    if (onTabSelected != null) {
      onTabSelected!(index);
      return;
    }

    if (index == currentIndex) {
      return;
    }

    Navigator.pushReplacementNamed(context, _routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xs,
          AppSpacing.xs,
          AppSpacing.xs,
          AppSpacing.xs,
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) => _handleTap(context, index),
          destinations: _destinations,
        ),
      ),
    );
  }
}
