import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../design_system/design_system.dart';
import '../services/sound_service.dart';

/// One destination in [BottomNavBar].
///
/// Instagram-style pairing: [icon] is the outline glyph shown while the
/// tab is inactive, [selectedIcon] the filled glyph shown while active.
/// [badgeCount] renders a count badge over the icon (hidden at 0,
/// capped at "99+"); only pass real counts — never placeholder numbers.
class NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;

  /// Spoken suffix for the badge, e.g. "unread messages".
  final String badgeNoun;

  const NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
    this.badgeNoun = 'new',
  });

  NavItem copyWith({int? badgeCount}) => NavItem(
    icon: icon,
    selectedIcon: selectedIcon,
    label: label,
    badgeCount: badgeCount ?? this.badgeCount,
    badgeNoun: badgeNoun,
  );
}

/// Floating translucent pill navigation shared by both roles
/// (Instagram-style): frosted glass, rounded-full, floats over content,
/// a burgundy indicator pill slides to the active tab, icons switch
/// outline → filled with a small pop, and count badges scale in.
///
/// Pure callback widget — never pushes routes itself.
class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final List<NavItem> items;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    this.items = ownerItems,
  });

  /// Owner navigation (5). Profile is not a tab — it opens from the
  /// avatar at the top-right of owner screens.
  static const ownerItems = [
    NavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
    ),
    NavItem(
      icon: Icons.pets_outlined,
      selectedIcon: Icons.pets_rounded,
      label: 'My Pets',
    ),
    NavItem(
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
      label: 'Discover',
    ),
    NavItem(
      icon: Icons.medical_services_outlined,
      selectedIcon: Icons.medical_services_rounded,
      label: 'Health',
    ),
    NavItem(
      icon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
      label: 'Messages',
      badgeNoun: 'unread messages',
    ),
  ];

  /// Doctor navigation (5). Cases live as a section inside Home;
  /// Recheck and Records live as sections inside Visits — see
  /// [SectionPillTabs] in the doctor workspace.
  static const doctorItems = [
    NavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
      badgeNoun: 'new case requests',
    ),
    NavItem(
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
      label: 'Dates',
    ),
    NavItem(
      icon: Icons.medical_services_outlined,
      selectedIcon: Icons.medical_services_rounded,
      label: 'Visits',
      badgeNoun: 'confirmed visits waiting',
    ),
    NavItem(
      icon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
      label: 'Chats',
      badgeNoun: 'unread messages',
    ),
    NavItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final current = currentIndex.clamp(0, items.length - 1);
    final slideDuration = VetMotion.duration(context, VetMotion.medium);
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
                color: palette.surface.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: palette.border.withValues(alpha: 0.8),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 28,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = constraints.maxWidth / items.length;
                  return Stack(
                    children: [
                      // Sliding active pill (behind the tab content).
                      AnimatedPositioned(
                        duration: slideDuration,
                        curve: VetMotion.spring,
                        left: current * itemWidth,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: _NavTab(
                                item: items[i],
                                selected: i == current,
                                onTap: () {
                                  if (i != current) SoundService.tap();
                                  onTabSelected(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = selected ? palette.onPrimary : palette.muted;
    final badge = item.badgeCount;
    return Semantics(
      button: true,
      selected: selected,
      label: badge > 0 ? '${item.label}, $badge ${item.badgeNoun}' : item.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        // Visual label/badge excluded: the Semantics label above
        // already announces "Messages, 3 unread messages" once.
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Outline → filled swap with a springy pop on select.
                    AnimatedSwitcher(
                      duration: VetMotion.duration(context, VetMotion.fast),
                      switchInCurve: VetMotion.spring,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.72,
                          end: 1,
                        ).animate(animation),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        selected ? item.selectedIcon : item.icon,
                        key: ValueKey(selected),
                        size: 23,
                        color: foreground,
                      ),
                    ),
                    if (badge > 0)
                      Positioned(
                        top: -5,
                        right: -11,
                        child: _CountBadge(count: badge),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: VetMotion.duration(context, VetMotion.fast),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? palette.onPrimary : palette.muted,
                  ),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Count badge that pops in when it first appears / changes.
class _CountBadge extends StatelessWidget {
  final int count;
  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedSwitcher(
      duration: VetMotion.duration(context, VetMotion.fast),
      switchInCurve: VetMotion.spring,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Container(
        key: ValueKey(count),
        constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
        decoration: BoxDecoration(
          color: palette.danger,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.surface, width: 1.4),
        ),
        alignment: Alignment.center,
        child: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(
            fontSize: 9.5,
            height: 1,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// In-tab section switcher (e.g. doctor Home: Overview / Cases;
/// Visits: Visits / Recheck / Records). Same pill language as
/// [BottomNavBar]: a burgundy indicator slides between sections.
class SectionPillTabs extends StatelessWidget {
  final List<String> labels;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  const SectionPillTabs({
    super.key,
    required this.labels,
    required this.currentIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final current = currentIndex.clamp(0, labels.length - 1);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.chipFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border.withValues(alpha: 0.7)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: VetMotion.duration(context, VetMotion.medium),
                curve: VetMotion.spring,
                left: current * itemWidth,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == current,
                        label: labels[i],
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            if (i != current) SoundService.tap();
                            onSelected(i);
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 38),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: AnimatedDefaultTextStyle(
                              duration: VetMotion.duration(
                                context,
                                VetMotion.fast,
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: i == current
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: i == current
                                    ? palette.onPrimary
                                    : palette.muted,
                              ),
                              child: Text(
                                labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
