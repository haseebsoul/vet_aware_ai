import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// Shared five-tab navigation. MainShell retains ownership of the selected tab.
class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabSelected;

  const BottomNavBar({
    super.key,
    int? currentIndex,
    int? activeIndex,
    this.onTabSelected,
  }) : currentIndex = currentIndex ?? activeIndex ?? 0;

  void _handleTap(BuildContext context, int index) {
    if (onTabSelected != null) {
      onTabSelected!(index);
      return;
    }

    if (index == currentIndex) return;

    const routes = <String>[
      '/home',
      '/pets',
      '/check',
      '/learn',
      '/profile',
    ];
    Navigator.pushReplacementNamed(context, routes[index]);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.oat,
        border: const Border(
          top: BorderSide(color: AppTheme.border, width: 0.8),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
          child: Container(
            height: 66,
            decoration: BoxDecoration(
              color: AppTheme.paper,
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: AppTheme.border),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.forest.withValues(alpha: 0.055),
                  blurRadius: 18,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                _buildTab(context, index: 0, icon: Icons.home_rounded, label: 'Home'),
                _buildTab(context, index: 1, icon: Icons.pets_rounded, label: 'Pets'),
                _buildCheckTab(context),
                _buildTab(context, index: 3, icon: Icons.menu_book_rounded, label: 'Learn'),
                _buildTab(context, index: 4, icon: Icons.person_rounded, label: 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = currentIndex == index;
    final color = selected ? AppTheme.emerald : AppTheme.muted;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
        child: InkWell(
          onTap: () => _handleTap(context, index),
          borderRadius: BorderRadius.circular(17),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected ? AppTheme.sage : Colors.transparent,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 21),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckTab(BuildContext context) {
    final selected = currentIndex == 2;
    return Expanded(
      child: InkWell(
        onTap: () => _handleTap(context, 2),
        borderRadius: BorderRadius.circular(17),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              width: selected ? 43 : 40,
              height: selected ? 43 : 40,
              decoration: BoxDecoration(
                color: selected ? AppTheme.emeraldDeep : AppTheme.emerald,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.emerald.withValues(alpha: selected ? 0.22 : 0.12),
                    blurRadius: selected ? 12 : 7,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Check',
              style: TextStyle(
                color: selected ? AppTheme.emeraldDeep : AppTheme.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
