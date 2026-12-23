import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// VetAware motion system — native Flutter only (no extra packages).
///
/// Every widget here respects reduced motion: when the platform reports
/// [MediaQueryData.disableAnimations] the child is shown in its final
/// state immediately (no fade, slide, scale, shimmer or counting).
class VetMotion {
  VetMotion._();

  static const Duration fast = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration reveal = Duration(milliseconds: 520);
  static const Duration page = Duration(milliseconds: 340);
  static const Duration staggerStep = Duration(milliseconds: 65);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// True when the user/platform asked for reduced motion.
  static bool reducedMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// [duration] collapsed to zero under reduced motion.
  static Duration duration(BuildContext context, Duration duration) =>
      reducedMotion(context) ? Duration.zero : duration;

  /// Stagger delay for the [index]-th item (capped so long lists do not
  /// lag), collapsed to zero under reduced motion.
  static Duration stagger(BuildContext context, int index) =>
      reducedMotion(context)
      ? Duration.zero
      : staggerStep * math.min(index, 10);
}

extension VetMotionContext on BuildContext {
  bool get reducedMotion => VetMotion.reducedMotion(this);
}

/// Fade + rise reveal played once when the widget is first built, with an
/// optional [delay] for staggering siblings:
///
/// ```dart
/// AnimatedReveal(index: i, child: card) // delay = i * 65ms (capped)
/// ```
class AnimatedReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration? delay;
  final Duration duration;
  final double offsetY;
  final double offsetX;
  final Curve curve;

  const AnimatedReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.delay,
    this.duration = VetMotion.reveal,
    this.offsetY = 18,
    this.offsetX = 0,
    this.curve = VetMotion.easeOut,
  });

  @override
  State<AnimatedReveal> createState() => _AnimatedRevealState();
}

class _AnimatedRevealState extends State<AnimatedReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (VetMotion.reducedMotion(context)) {
      _timer?.cancel();
      _controller.value = 1;
      _started = true;
      return;
    }
    if (_started) return;
    _started = true;
    final delay = widget.delay ?? VetMotion.stagger(context, widget.index);
    if (delay == Duration.zero) {
      // Start after first frame so the initial (hidden) state is painted.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
    } else {
      _timer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = widget.curve.transform(_controller.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(widget.offsetX * (1 - t), widget.offsetY * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Scroll-triggered fade + rise reveal (no VisibilityDetector package).
///
/// Listens to the nearest ancestor [Scrollable]'s position and checks this
/// widget's [RenderBox] against the viewport on every scroll tick and on
/// first layout; reveals once when it enters the viewport. Outside a
/// scrollable it behaves like [AnimatedReveal].
class ScrollReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final double offsetY;

  /// Fraction of the viewport height the widget's top must cross before
  /// revealing (0.92 = just before fully entering).
  final double visibilityThreshold;

  const ScrollReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = VetMotion.reveal,
    this.offsetY = 22,
    this.visibilityThreshold = 0.92,
  });

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  ScrollPosition? _position;
  Timer? _timer;
  bool _revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (VetMotion.reducedMotion(context)) {
      _reveal(immediate: true);
      return;
    }
    final position = Scrollable.maybeOf(context)?.position;
    if (!identical(position, _position)) {
      _position?.removeListener(_checkVisibility);
      _position = position;
      _position?.addListener(_checkVisibility);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  void _checkVisibility() {
    if (_revealed || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final entered =
        top < viewportHeight * widget.visibilityThreshold &&
        top + box.size.height > 0;
    if (entered) _reveal();
  }

  void _reveal({bool immediate = false}) {
    if (_revealed && !immediate) return;
    _revealed = true;
    _position?.removeListener(_checkVisibility);
    if (immediate) {
      _timer?.cancel();
      _controller.value = 1;
      return;
    }
    final delay = VetMotion.stagger(context, widget.index);
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _position?.removeListener(_checkVisibility);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = VetMotion.easeOut.transform(_controller.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Convenience: stagger a list of section/card widgets with [ScrollReveal].
extension VetStagger on List<Widget> {
  List<Widget> scrollRevealed() => [
    for (var i = 0; i < length; i++) ScrollReveal(index: i, child: this[i]),
  ];

  List<Widget> revealed() => [
    for (var i = 0; i < length; i++) AnimatedReveal(index: i, child: this[i]),
  ];
}

/// Press feedback: scales the child down slightly while a pointer is down.
/// Uses [Listener] (not a gesture recognizer) so the child's own taps,
/// ink splashes and semantics keep working untouched.
class PressScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;
  final bool enabled;

  const PressScale({
    super.key,
    required this.child,
    this.pressedScale = 0.97,
    this.enabled = true,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active =
        widget.enabled && _pressed && !VetMotion.reducedMotion(context);
    return Listener(
      onPointerDown: widget.enabled ? (_) => _set(true) : null,
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: active ? widget.pressedScale : 1,
        duration: VetMotion.duration(context, VetMotion.fast),
        curve: VetMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Shimmering placeholder block for loading states. Static under reduced
/// motion. Colours come from the active palette so all themes apply.
class Skeleton extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const Skeleton({super.key, this.width, this.height = 16, this.radius = 10});

  const Skeleton.circle({super.key, double size = 48})
    : width = size,
      height = size,
      radius = 999;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (VetMotion.reducedMotion(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Loading',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final shift = -1 + 2 * _controller.value;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment(-1 + shift, 0),
                end: Alignment(1 + shift, 0),
                colors: [p.chipFill, p.border, p.chipFill],
                stops: const [0.25, 0.5, 0.75],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Card-shaped skeleton (avatar + two lines + block) for list loading.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(VetTokens.radiusCard),
        border: Border.all(color: context.palette.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Skeleton.circle(size: 44),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 140, height: 14),
                    SizedBox(height: 8),
                    Skeleton(width: 90, height: 12),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Skeleton(height: 72, radius: 14),
        ],
      ),
    );
  }
}

/// A short stack of [SkeletonCard]s for whole-list loading states.
class SkeletonList extends StatelessWidget {
  final int count;
  final EdgeInsets padding;
  const SkeletonList({
    super.key,
    this.count = 3,
    this.padding = const EdgeInsets.all(VetTokens.screenPadding),
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, _) => const SkeletonCard(),
    );
  }
}

/// Counts from [from] to [value] whenever [value] changes. Shows the final
/// value instantly under reduced motion.
class AnimatedCounter extends StatelessWidget {
  final num value;
  final num from;
  final int decimals;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.from = 0,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 800),
  });

  String _format(double v) {
    final fixed = v.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final whole = parts.first;
    final sign = whole.startsWith('-') ? '-' : '';
    final digits = sign.isEmpty ? whole : whole.substring(1);
    final grouped = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    final fraction = parts.length > 1 ? '.${parts[1]}' : '';
    return '$prefix$sign$grouped$fraction$suffix';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from.toDouble(), end: value.toDouble()),
      duration: VetMotion.duration(context, duration),
      curve: VetMotion.easeOut,
      builder: (context, v, _) => Text(_format(v), style: style),
    );
  }
}

/// Badge that pops (scale + fade) whenever its [count]/[label] changes.
/// With [child], renders as an overlay badge on the child's top end;
/// without, renders as a standalone pill. Hidden when count is 0 unless
/// [showZero].
class AnimatedBadge extends StatelessWidget {
  final int? count;
  final String? label;
  final Widget? child;
  final bool showZero;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AnimatedBadge({
    super.key,
    this.count,
    this.label,
    this.child,
    this.showZero = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final text = label ?? '${count ?? 0}';
    final visible = label != null || showZero || (count ?? 0) > 0;
    final pill = AnimatedSwitcher(
      duration: VetMotion.duration(context, VetMotion.medium),
      switchInCurve: VetMotion.spring,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: visible
          ? Container(
              key: ValueKey(text),
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: backgroundColor ?? context.palette.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: Text(
                text,
                style: TextStyle(
                  color: foregroundColor ?? context.palette.onPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            )
          : const SizedBox.shrink(key: ValueKey('hidden')),
    );
    if (child == null) return pill;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child!,
        Positioned(top: -6, right: -6, child: pill),
      ],
    );
  }
}

/// Fade + slight rise/scale page transition. Instant under reduced motion.
class VetPageRoute<T> extends PageRouteBuilder<T> {
  VetPageRoute({
    required WidgetBuilder builder,
    super.settings,
    Duration duration = VetMotion.page,
  }) : super(
         transitionDuration: duration,
         reverseTransitionDuration: duration,
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           if (VetMotion.reducedMotion(context)) return child;
           final curved = CurvedAnimation(
             parent: animation,
             curve: VetMotion.easeOut,
             reverseCurve: Curves.easeInCubic,
           );
           return FadeTransition(
             opacity: curved,
             child: SlideTransition(
               position: Tween<Offset>(
                 begin: const Offset(0, 0.035),
                 end: Offset.zero,
               ).animate(curved),
               child: ScaleTransition(
                 scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
                 child: child,
               ),
             ),
           );
         },
       );
}

/// Route-builder helper mirroring [MaterialPageRoute]'s call shape.
Route<T> vetPageRoute<T>({
  required WidgetBuilder builder,
  RouteSettings? settings,
}) => VetPageRoute<T>(builder: builder, settings: settings);

extension VetNavigatorMotion on NavigatorState {
  Future<T?> pushVet<T>(Widget page) =>
      push<T>(VetPageRoute<T>(builder: (_) => page));
}

/// Hero with a fade flight shuttle (avoids the default stretchy shuttle
/// for photos/cards) and reduced-motion awareness via [Hero] itself.
class VetHero extends StatelessWidget {
  final Object tag;
  final Widget child;
  const VetHero({super.key, required this.tag, required this.child});

  /// Stable hero tag for a pet photo shared between list and detail.
  static String petTag(Object petId) => 'vet-pet-$petId';
  static String doctorTag(Object doctorId) => 'vet-doctor-$doctorId';
  static String productTag(Object productId) => 'vet-product-$productId';

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: tag,
      flightShuttleBuilder:
          (context, animation, direction, fromContext, toContext) =>
              FadeTransition(
                opacity: animation.drive(Tween<double>(begin: 0.35, end: 1)),
                child: toContext.widget,
              ),
      child: child,
    );
  }
}

/// Animated linear progress (health scores, completion, chart bars).
class AnimatedProgressBar extends StatelessWidget {
  final double value; // 0..1
  final double height;
  final Color? color;
  final Color? backgroundColor;
  const AnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: VetMotion.duration(context, const Duration(milliseconds: 700)),
      curve: VetMotion.easeOut,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: v,
          minHeight: height,
          color: color ?? context.palette.primary,
          backgroundColor: backgroundColor ?? context.palette.chipFill,
        ),
      ),
    );
  }
}

/// One bar in an [AnimatedBarChart].
class VetBarDatum {
  final String label;
  final double value;
  final Color? color;
  const VetBarDatum(this.label, this.value, {this.color});
}

/// Simple animated bar chart (the app has no chart package): bars grow
/// with a stagger, values count up, labels stay put. Static under
/// reduced motion.
class AnimatedBarChart extends StatelessWidget {
  final List<VetBarDatum> data;
  final double height;
  const AnimatedBarChart({super.key, required this.data, this.height = 140});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return SizedBox(height: height);
    final maxValue = data.map((d) => d.value).reduce(math.max);
    final scale = maxValue <= 0 ? 0.0 : 1 / maxValue;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < data.length; i++)
            Expanded(
              child: Semantics(
                label: '${data[i].label}: ${data[i].value.round()}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedCounter(
                      value: data[i].value,
                      style: TextStyle(
                        color: context.palette.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: 0,
                        end: (data[i].value * scale).clamp(0.0, 1.0),
                      ),
                      duration:
                          VetMotion.duration(
                            context,
                            const Duration(milliseconds: 700),
                          ) +
                          VetMotion.stagger(context, i),
                      curve: VetMotion.easeOut,
                      builder: (context, v, _) => Container(
                        height: math.max(4, (height - 52) * v),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: data[i].color ?? context.palette.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cross-fade + rise when [child]'s key changes (tab bodies, filters,
/// empty↔content swaps).
class FadeSlideSwitcher extends StatelessWidget {
  final Widget child;
  const FadeSlideSwitcher({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: VetMotion.duration(context, VetMotion.medium),
      switchInCurve: VetMotion.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
