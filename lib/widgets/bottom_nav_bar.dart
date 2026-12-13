import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Phone-first custom Trail Dock. MainShell supplies the selected index and
/// callback; route fallbacks preserve use by secondary standalone routes.
class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabSelected;

  const BottomNavBar({
    super.key,
    int? currentIndex,
    int? activeIndex,
    this.onTabSelected,
  }) : currentIndex = currentIndex ?? activeIndex ?? 0;

  static const List<_DockDestination> _destinations = [
    _DockDestination(Icons.home_rounded, 'Home', '/home'),
    _DockDestination(Icons.pets_rounded, 'Pets', '/pets'),
    _DockDestination(Icons.medical_services_rounded, 'Check', '/check'),
    _DockDestination(Icons.menu_book_rounded, 'Learn', '/learn'),
    _DockDestination(Icons.person_rounded, 'Profile', '/profile'),
  ];

  void _select(BuildContext context, int index) {
    if (index == currentIndex) return;
    if (onTabSelected != null) {
      onTabSelected!(index);
    } else {
      Navigator.pushReplacementNamed(context, _destinations[index].route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: AppColors.border),
          boxShadow: const [AppShadows.dock],
        ),
        child: Row(
          children: List.generate(_destinations.length, (index) {
            final destination = _destinations[index];
            final selected = currentIndex == index;
            return Expanded(
              child: Semantics(
                button: true,
                selected: selected,
                label: destination.label,
                child: Tooltip(
                  message: destination.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    onTap: () => _select(context, index),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppMetrics.touchTargetMinimum,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: AppMotion.duration(
                                context,
                                AppMotion.standard,
                              ),
                              width: selected ? 42 : 38,
                              height: 30,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.citronWash
                                    : AppColors.transparent,
                                borderRadius: BorderRadius.circular(AppRadii.md),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                destination.icon,
                                size: 22,
                                color: selected
                                    ? AppColors.cobaltDeep
                                    : AppColors.inkSoft,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              destination.label,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSmall.copyWith(
                                color: selected
                                    ? AppColors.ink
                                    : AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Wide-screen version of the same destinations and selected-index logic.
class TrailDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const TrailDock({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  static const List<_DockDestination> _destinations = [
    _DockDestination(Icons.home_rounded, 'Home', '/home'),
    _DockDestination(Icons.pets_rounded, 'Pets', '/pets'),
    _DockDestination(Icons.medical_services_rounded, 'Check', '/check'),
    _DockDestination(Icons.menu_book_rounded, 'Learn', '/learn'),
    _DockDestination(Icons.person_rounded, 'Profile', '/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppMetrics.dockWidth,
      margin: const EdgeInsets.all(AppSpacing.md),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: const [AppShadows.dock],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_destinations.length, (index) {
          final item = _destinations[index];
          final selected = currentIndex == index;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Semantics(
              button: true,
              selected: selected,
              label: item.label,
              child: Tooltip(
                message: item.label,
                child: InkWell(
                  onTap: () => onTabSelected(index),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: SizedBox(
                    width: AppMetrics.touchTargetMinimum,
                    height: AppMetrics.touchTargetMinimum + 24,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: AppMetrics.touchTargetMinimum,
                          height: AppMetrics.touchTargetMinimum,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.citronWash
                                : AppColors.transparent,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            item.icon,
                            color: selected
                                ? AppColors.cobaltDeep
                                : AppColors.inkSoft,
                            size: 23,
                          ),
                        ),
                        Text(
                          item.label,
                          maxLines: 1,
                          style: AppTypography.labelSmall.copyWith(
                            color: selected
                                ? AppColors.ink
                                : AppColors.inkSoft,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DockDestination {
  final IconData icon;
  final String label;
  final String route;

  const _DockDestination(this.icon, this.label, this.route);
}
