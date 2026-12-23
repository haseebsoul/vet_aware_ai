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

/// Floating pill navigation shared by both roles (pastel reference):
/// a white rounded-full bar floats over content and the selected tab
/// sits in a charcoal disc with a white filled icon; inactive tabs are
/// muted outline icons with labels. Count badges scale in.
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
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.border.withValues(alpha: 0.55)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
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
        ),
      ),
    );
  }
}

/// Reference name for the floating navigation; same widget, both roles.
typedef FloatingBottomNavigation = BottomNavBar;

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
    final foreground = selected ? palette.onCharcoal : palette.muted;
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
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Outline → filled swap with a springy pop on select.
                    AnimatedContainer(
                      duration: VetMotion.duration(context, VetMotion.fast),
                      curve: VetMotion.spring,
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: selected ? palette.charcoal : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: AnimatedSwitcher(
                        duration: VetMotion.duration(context, VetMotion.fast),
                        switchInCurve: VetMotion.spring,
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.72,
                                end: 1,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: Icon(
                          selected ? item.selectedIcon : item.icon,
                          key: ValueKey(selected),
                          size: 22,
                          color: foreground,
                        ),
                      ),
                    ),
                    if (badge > 0)
                      Positioned(
                        top: -3,
                        right: -6,
                        child: _CountBadge(count: badge),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: VetMotion.duration(context, VetMotion.fast),
                  style: TextStyle(
                    // AnimatedDefaultTextStyle replaces (not merges) the
                    // ambient style, so carry the theme font explicitly
                    // or labels fall back to the platform/test font.
                    fontFamily:
                        Theme.of(context).textTheme.bodyMedium?.fontFamily,
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? palette.ink : palette.muted,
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

/// In-tab section switcher (e.g. doctor Visits: Visits / Recheck /
/// Records). Same pill language as [BottomNavBar]: a charcoal
/// indicator slides between sections on a white pill.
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
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border.withValues(alpha: 0.55)),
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
                    color: palette.charcoal,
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
