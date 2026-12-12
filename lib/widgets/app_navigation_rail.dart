import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Wide-screen navigation counterpart to BottomNavBar.
///
/// MainShell owns the selected index and supplies the same callback to the
/// rail and the bottom bar, so only presentation changes at the breakpoint.
class AppNavigationRail extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const AppNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  static const List<NavigationRailDestination> _destinations = [
    NavigationRailDestination(
      icon: Icon(Icons.home_rounded),
      selectedIcon: Icon(Icons.home_rounded),
      label: Text('Home'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.pets_rounded),
      selectedIcon: Icon(Icons.pets_rounded),
      label: Text('Pets'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.medical_services_rounded),
      selectedIcon: Icon(Icons.medical_services_rounded),
      label: Text('Check'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.menu_book_rounded),
      selectedIcon: Icon(Icons.menu_book_rounded),
      label: Text('Learn'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.person_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: Text('Profile'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppMetrics.navigationRailWidth,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
              ),
              child: Column(
                children: [
                  Container(
                    width: AppMetrics.avatarMedium,
                    height: AppMetrics.avatarMedium,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.pets_rounded,
                      color: AppColors.primary,
                      size: AppMetrics.iconBrand,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'VetAware AI',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: NavigationRail(
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                labelType: NavigationRailLabelType.all,
                groupAlignment: AppMetrics.navigationRailGroupAlignment,
                minWidth: AppMetrics.navigationRailWidth,
                destinations: _destinations,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(
                bottom: AppSpacing.lg,
                left: AppSpacing.xs,
                right: AppSpacing.xs,
              ),
              child: Text(
                'PET CARE',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textMuted,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
