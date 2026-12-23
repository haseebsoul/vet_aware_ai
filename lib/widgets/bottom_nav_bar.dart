import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../design_system/design_system.dart';
import '../services/sound_service.dart';

/// Floating translucent pill navigation (reference style): frosted glass,
/// rounded-full, floats over content, active tab is a burgundy pill. Pure callback widget — never pushes routes itself.
class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  /// Owner navigation. Profile is not a tab — it opens from the
  /// avatar at the top-right of owner screens.
  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.pets_rounded, 'My Pets'),
    (Icons.explore_rounded, 'Discover'),
    (Icons.medical_services_rounded, 'Health'),
    (Icons.chat_bubble_rounded, 'Messages'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: context.palette.surface.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: context.palette.border.withValues(alpha: 0.8),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 28,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == currentIndex,
                        label: _items[i].$2,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            if (i != currentIndex) SoundService.tap();
                            onTabSelected(i);
                          },
                          child: AnimatedContainer(
                            duration: VetMotion.duration(
                              context,
                              VetMotion.fast,
                            ),
                            constraints: const BoxConstraints(minHeight: 54),
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: BoxDecoration(
                              color: i == currentIndex
                                  ? context.palette.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _items[i].$1,
                                  size: 22,
                                  color: i == currentIndex
                                      ? context.palette.onPrimary
                                      : context.palette.muted,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _items[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: i == currentIndex
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: i == currentIndex
                                        ? Colors.white
                                        : context.palette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
