import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

class BottomNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onPets;
  final VoidCallback? onFindVet;
  final VoidCallback? onAppointments;
  final VoidCallback? onReminders;
  final bool isRail;

  const BottomNavBar({
    super.key,
    int? currentIndex,
    int? activeIndex,
    this.onTabSelected,
    this.onPets,
    this.onFindVet,
    this.onAppointments,
    this.onReminders,
    this.isRail = false,
  }) : currentIndex = currentIndex ?? activeIndex ?? 0;

  @override
  BottomNavBarState createState() => BottomNavBarState();
}

class BottomNavBarState extends State<BottomNavBar> {
  final _dockKey = GlobalKey();
  OverlayEntry? _bloom;
  int _indicator = 0;

  void showBloom() => _showBloom();

  @override
  void initState() {
    super.initState();
    _indicator = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant BottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex)
      setState(() => _indicator = widget.currentIndex);
  }

  @override
  void dispose() {
    _removeBloom();
    super.dispose();
  }

  void _select(BuildContext context, int index) {
    if (_indicator != index) setState(() => _indicator = index);
    HapticFeedback.selectionClick();
    if (widget.onTabSelected != null) {
      widget.onTabSelected!(index);
      return;
    }
    if (index == widget.currentIndex) return;
    const routes = ['/home', '/pets', '/check', '/learn', '/profile'];
    Navigator.pushReplacementNamed(context, routes[index]);
  }

  void _showBloom() {
    if (_bloom != null) return;
    final render = _dockKey.currentContext?.findRenderObject() as RenderBox?;
    if (render == null) return;
    final origin = render.localToGlobal(
      Offset(
        render.size.width / 2,
        render.size.height / 2 - (widget.isRail ? 0 : 20),
      ),
    );
    final actions = <({String label, IconData icon, VoidCallback? callback})>[
      (label: 'Pets', icon: Icons.pets_rounded, callback: widget.onPets),
      (
        label: 'Find Vet',
        icon: Icons.search_rounded,
        callback: widget.onFindVet,
      ),
      (
        label: 'Appointments',
        icon: Icons.event_rounded,
        callback: widget.onAppointments,
      ),
      (
        label: 'Reminders',
        icon: Icons.notifications_active_rounded,
        callback: widget.onReminders,
      ),
    ];
    _bloom = OverlayEntry(
      builder: (overlayContext) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeBloom,
              child: ColoredBox(color: AppColors.night.withValues(alpha: .42)),
            ),
          ),
          for (var i = 0; i < actions.length; i++)
            _BloomAction(
              label: actions[i].label,
              icon: actions[i].icon,
              center: Offset(
                origin.dx +
                    100 * math.cos([150, 112, 68, 30][i] * math.pi / 180),
                origin.dy -
                    100 * math.sin([150, 112, 68, 30][i] * math.pi / 180),
              ),
              delay: Duration(milliseconds: 40 * i),
              onTap: () {
                _removeBloom();
                actions[i].callback?.call();
              },
            ),
          Positioned(
            left: origin.dx - 32,
            top: origin.dy - 32,
            child: IgnorePointer(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.coral,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: AppColors.night,
                  size: 27,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_bloom!);
  }

  void _removeBloom() {
    _bloom?.remove();
    _bloom = null;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isRail) return _buildRail(context);
    return SizedBox(
      height: 102,
      child: SafeArea(
        top: false,
        child: Center(
          child: Container(
            key: _dockKey,
            margin: const EdgeInsets.fromLTRB(18, 8, 18, 10),
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.night,
              borderRadius: BorderRadius.circular(36),
              boxShadow: [
                BoxShadow(
                  color: AppColors.night.withValues(alpha: .20),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                _tab(context, 0, Icons.home_rounded, 'Home'),
                _tab(context, 1, Icons.pets_rounded, 'Pets'),
                _checkButton(context),
                _tab(context, 3, Icons.menu_book_rounded, 'Learn'),
                _tab(context, 4, Icons.person_rounded, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _checkButton(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: () => _select(context, 2),
      onLongPress: _showBloom,
      child: Center(
        child: Transform.translate(
          offset: const Offset(0, -20),
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.coral,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.canvas, width: 5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.night.withValues(alpha: .25),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.medical_services_rounded,
              color: AppColors.night,
              size: 26,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _tab(BuildContext context, int index, IconData icon, String label) {
    final selected = widget.currentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _select(context, index),
        child: SizedBox(
          height: 72,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                left: selected ? 8 : 1000,
                right: selected ? 8 : -1000,
                top: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: selected ? AppColors.teal : AppColors.onNight,
                    size: 22,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? AppColors.teal : AppColors.onNight,
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRail(BuildContext context) => SafeArea(
    child: Container(
      key: _dockKey,
      width: 88,
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final item in [
            (0, Icons.home_rounded, 'Home'),
            (1, Icons.pets_rounded, 'Pets'),
            (2, Icons.medical_services_rounded, 'Check'),
            (3, Icons.menu_book_rounded, 'Learn'),
            (4, Icons.person_rounded, 'Profile'),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: IconButton(
                onPressed: () => _select(context, item.$1),
                tooltip: item.$3,
                icon: Icon(
                  item.$2,
                  color: widget.currentIndex == item.$1
                      ? AppColors.teal
                      : AppColors.onNight,
                  size: 24,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _BloomAction extends StatefulWidget {
  final String label;
  final IconData icon;
  final Offset center;
  final Duration delay;
  final VoidCallback onTap;
  const _BloomAction({
    required this.label,
    required this.icon,
    required this.center,
    required this.delay,
    required this.onTap,
  });
  @override
  State<_BloomAction> createState() => _BloomActionState();
}

class _BloomActionState extends State<_BloomAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: widget.center.dx - 26,
    top: widget.center.dy - 26,
    child: ScaleTransition(
      scale: _scale,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        elevation: 6,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: SizedBox(
            width: 52,
            height: 52,
            child: Tooltip(
              message: widget.label,
              child: Icon(widget.icon, color: AppColors.night, size: 23),
            ),
          ),
        ),
      ),
    ),
  );
}
