import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// EndShift v4.5 · Mobile Fluid Physics Engine
///
/// Three motion paradigms, translated for 90/120Hz Android touchscreens:
/// 1. **Niri compositor**: one continuous horizontal strip, immediate input
///    response, columns that float apart while the strip is in motion.
/// 2. **Apple Fluid Interfaces (WWDC18)**: soft mobile springs (response
///    0.32s–0.38s), velocity hand-off, the real UIScrollView rubber-band
///    `(1 - 1 / (x·c/d + 1))·d`, and instant touch-down feedback.
/// 3. **Android**: system predictive-back drives in-app surfaces, plus Material 3
///    Expressive spatial (springy) vs. effects (critically damped) split.
///
/// v4.5 rules that keep 120Hz frames cheap:
/// - Animated wrappers NEVER change widget type per frame (a ClipRRect that
///   toggles on/off re-mounts the whole page below it). Clips stay in the tree
///   and only flip `clipBehavior`.
/// - Navigation changes never rebuild page bodies (see `AppController.navigation`).
abstract final class NiriSpring {
  /// Converts `(stiffness, dampingRatio)` into Flutter's `SpringDescription`.
  /// Formula: `damping = 2 * zeta * sqrt(k * m)`.
  static SpringDescription fromParams(
    double stiffness, {
    double mass = 1.0,
    double dampingRatio = 1.0,
  }) {
    final damping = 2.0 * dampingRatio * math.sqrt(stiffness * mass);
    return SpringDescription(mass: mass, stiffness: stiffness, damping: damping);
  }

  /// Backward-compatible alias for critically damped springs.
  static SpringDescription criticallyDamped(double stiffness,
          {double mass = 1.0, double dampingRatio = 1.0}) =>
      fromParams(stiffness, mass: mass, dampingRatio: dampingRatio);

  /// 4-tab horizontal viewport strip (`response ≈ 0.375s`, `zeta = 0.92`).
  static final SpringDescription view = fromParams(280.0, dampingRatio: 0.92);

  /// Detail overlay drill-down & swipe-to-return (`response ≈ 0.35s`, `zeta = 0.94`).
  static final SpringDescription overlay =
      fromParams(320.0, dampingRatio: 0.94);

  /// Tactile spatial indicators & bottom bar pill (`k = 380`, `zeta = 0.82`).
  static final SpringDescription snappy = fromParams(380.0, dampingRatio: 0.82);

  /// Touch-down yield: very fast, critically damped (felt the instant a finger lands).
  static final SpringDescription pressDown =
      fromParams(2200.0, dampingRatio: 1.0);

  /// Touch-up release: softer spring-back with a barely visible rebound.
  static final SpringDescription pressUp = fromParams(520.0, dampingRatio: 0.62);

  /// Floating-column lift as a finger engages the strip.
  static final SpringDescription liftIn = fromParams(520.0, dampingRatio: 1.0);

  /// Columns flatten back to full-bleed as the strip lands.
  static final SpringDescription liftOut = fromParams(240.0, dampingRatio: 1.0);

  /// Bottom sheets: critically damped so the sheet edge never overshoots.
  static final SpringDescription sheet = fromParams(300.0, dampingRatio: 1.0);

  /// Dialogs: tiny scale settle with a hint of life.
  static final SpringDescription dialog = fromParams(420.0, dampingRatio: 0.82);

  /// Tight settling tolerance (mirrors niri's `epsilon = 0.0001` anti-jump rule).
  static const Tolerance tolerance = Tolerance(
    distance: 0.0002,
    velocity: 0.0002,
  );

  /// UIScrollView rubber-band coefficient.
  static const double rubberBandCoefficient = 0.55;

  /// Apple UIScrollView rubber-band: `f(x) = (1 - 1 / (x·c/d + 1))·d`.
  /// Slope `c = 0.55` at the edge (never moves faster than the finger),
  /// asymptotically approaching [maxPull].
  static double rubberBand(double overscroll, {double maxPull = 0.24}) {
    if (overscroll == 0.0) return 0.0;
    final x = overscroll.abs();
    final f =
        maxPull * (1.0 - 1.0 / (x * rubberBandCoefficient / maxPull + 1.0));
    return overscroll.sign * f;
  }

  /// Inverse of [rubberBand]: recovers the raw finger overscroll for a displayed
  /// offset, so grabbing a strip mid-bounce continues without a jump.
  static double inverseRubberBand(double displayed, {double maxPull = 0.24}) {
    if (displayed == 0.0) return 0.0;
    final f = displayed.abs().clamp(0.0, maxPull * 0.999);
    final x =
        (maxPull / rubberBandCoefficient) * (1.0 / (1.0 - f / maxPull) - 1.0);
    return displayed.sign * x;
  }

  /// Smooth 0→1→0 bump between integer positions (`sin²(π·x)`): zero slope at
  /// rest and at the midpoint, so nothing kinks while gliding across tabs.
  static double glide(double position) {
    final s = math.sin(math.pi * position);
    return s * s;
  }
}

/// Maps a [SpringDescription] onto a fixed-duration [Curve] so framework-driven
/// transitions (bottom sheets, dialogs) share the gesture surfaces' physics.
class NiriSpringCurve extends Curve {
  NiriSpringCurve(this.spring, this.seconds)
      : _sim = SpringSimulation(spring, 0.0, 1.0, 0.0);

  final SpringDescription spring;
  final double seconds;
  final SpringSimulation _sim;

  @override
  double transformInternal(double t) => _sim.x(t * seconds);
}

/// Shared presentation styles for sheets and dialogs.
abstract final class NiriTransitions {
  /// Bottom sheet rise: critically damped spring (no edge overshoot); fast exit.
  static final AnimationStyle sheet = AnimationStyle(
    curve: NiriSpringCurve(NiriSpring.sheet, 0.52),
    duration: const Duration(milliseconds: 520),
    reverseCurve: Curves.easeOutCubic,
    reverseDuration: const Duration(milliseconds: 220),
  );

  /// Dialog scale curve: light spring with subtle settle.
  static final Curve dialogCurve = NiriSpringCurve(NiriSpring.dialog, 0.36);

  /// Dialog fade, paced by a soft spring.
  static final AnimationStyle dialog = AnimationStyle(
    curve: Curves.easeOutCubic,
    duration: const Duration(milliseconds: 340),
    reverseCurve: Curves.easeOutCubic,
    reverseDuration: const Duration(milliseconds: 160),
  );
}

/// Spring-driven modal dialog: crisp non-overshooting fade + subtle `0.94 → 1.0`
/// spatial scale settle (Material 3 Expressive effects-vs-spatial split).
Future<T?> showNiriDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration:
        reducedMotion ? Duration.zero : const Duration(milliseconds: 340),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, animation, _, child) {
      if (reducedMotion) return child;
      final isForward = animation.status != AnimationStatus.reverse;
      final scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: NiriTransitions.dialogCurve,
          reverseCurve: Curves.easeOutCubic,
        ),
      );
      final opacityAnim = CurvedAnimation(
        parent: animation,
        curve: isForward
            ? const Interval(0.0, 0.55, curve: Curves.easeOut)
            : Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: opacityAnim,
        child: ScaleTransition(scale: scaleAnim, child: child),
      );
    },
  );
}

/// Global scroll behavior using springy deceleration instead of a hard clamp.
class NiriScrollBehavior extends MaterialScrollBehavior {
  const NiriScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      decelerationRate: ScrollDecelerationRate.fast,
      parent: AlwaysScrollableScrollPhysics(),
    );
  }
}

/// Instant tactile touch-down feedback (iOS / Material 3 Expressive).
///
/// v4.5: the yield starts on the raw pointer-down event. A `GestureDetector`
/// alone only reports `onTapDown` after the 100ms press timeout whenever it
/// competes with a scroll view or the tab strip, which made every button feel
/// late. The press is released as soon as the finger travels past touch slop
/// (it became a scroll), and springs back with a soft rebound.
class EfPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  const EfPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.955,
  });

  @override
  State<EfPressScale> createState() => _EfPressScaleState();
}

class _EfPressScaleState extends State<EfPressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController.unbounded(vsync: this, value: 1.0);
  bool _down = false;
  int? _pointer;
  Offset _downPosition = Offset.zero;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _setPressed(bool down) {
    if (_down == down) return;
    _down = down;
    final target = down ? widget.pressedScale : 1.0;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _ctrl.value = target;
      return;
    }
    _ctrl.animateWith(SpringSimulation(
      down ? NiriSpring.pressDown : NiriSpring.pressUp,
      _ctrl.value,
      target,
      _ctrl.velocity,
      tolerance: NiriSpring.tolerance,
    ));
  }

  void _onPointerDown(PointerDownEvent e) {
    if (widget.onTap == null || _pointer != null) return;
    _pointer = e.pointer;
    _downPosition = e.position;
    _setPressed(true);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    if ((e.position - _downPosition).distance > kTouchSlop) {
      _setPressed(false);
    }
  }

  void _onPointerEnd(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    _setPressed(false);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapCancel: () => _setPressed(false),
        child: ScaleTransition(scale: _ctrl, child: widget.child),
      ),
    );
  }
}

/// Niri-style horizontal viewport strip for the 4 top-level tabs.
///
/// v4.5 changes over v4.4:
/// - **No re-mounts mid-swipe.** v4.4 swapped `ClipRRect(child)` ↔ `child` as
///   the corner radius crossed 0.25px, which destroyed and rebuilt the whole
///   tab page at the start and end of every swipe (lost state + dropped frames).
/// - **Finger-true engagement lift.** Column gap / depth / corner radius ride a
///   separate spring that rises when a finger engages and lands as the strip
///   settles. v4.4 derived it from position (`|pos - round(pos)|`), which kinked
///   at the midpoint and pulsed on every multi-tab jump.
/// - Real UIScrollView rubber-band with continuous return from overscroll.
class NiriViewportStrip extends StatefulWidget {
  final int index;
  final List<Widget> children;
  final ValueChanged<int> onIndexChanged;
  final bool swipeEnabled;
  final ValueNotifier<double>? positionNotifier;
  final Color dividerColor;

  const NiriViewportStrip({
    super.key,
    required this.index,
    required this.children,
    required this.onIndexChanged,
    this.swipeEnabled = true,
    this.positionNotifier,
    this.dividerColor = const Color(0x22000000),
  });

  /// Column gap (logical px) at full lift.
  static const double gutter = 12.0;

  /// Depth scale lost at full lift.
  static const double depth = 0.026;

  /// Corner radius at full lift.
  static const double radius = 12.0;

  @override
  State<NiriViewportStrip> createState() => _NiriViewportStripState();
}

class _NiriViewportStripState extends State<NiriViewportStrip>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _lift;
  late final Listenable _frame;
  bool _dragging = false;
  double _dragRaw = 0.0;
  double _target = 0.0;
  double _liftGoal = 0.0;

  bool get _reducedMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  double get _maxIdx => (widget.children.length - 1).toDouble();

  @override
  void initState() {
    super.initState();
    _target = widget.index.toDouble();
    _ctrl = AnimationController.unbounded(vsync: this, value: _target);
    _lift = AnimationController.unbounded(vsync: this, value: 0.0);
    _frame = Listenable.merge([_ctrl, _lift]);
    _ctrl.addListener(_onPositionTick);
    _syncNotifier();
  }

  void _syncNotifier() {
    final notifier = widget.positionNotifier;
    if (notifier != null) {
      notifier.value = _ctrl.value.clamp(0.0, _maxIdx);
    }
  }

  void _onPositionTick() {
    _syncNotifier();
    // Land the floating columns as the strip approaches its resting tab.
    if (!_dragging && _liftGoal > 0.0 && (_ctrl.value - _target).abs() < 0.35) {
      _setLift(0.0);
    }
  }

  void _setLift(double goal) {
    if (_liftGoal == goal) return;
    _liftGoal = goal;
    if (_reducedMotion) {
      _lift.value = 0.0;
      return;
    }
    _lift.animateWith(SpringSimulation(
      goal > 0 ? NiriSpring.liftIn : NiriSpring.liftOut,
      _lift.value,
      goal,
      _lift.velocity,
      tolerance: NiriSpring.tolerance,
    ));
  }

  @override
  void didUpdateWidget(covariant NiriViewportStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index &&
        !_dragging &&
        widget.index.toDouble() != _target) {
      _springTo(widget.index.toDouble(), velocity: _ctrl.velocity);
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onPositionTick);
    _ctrl.dispose();
    _lift.dispose();
    super.dispose();
  }

  void _springTo(double target, {double velocity = 0.0}) {
    _target = target;
    if (_reducedMotion) {
      _ctrl.value = target;
      _lift.value = 0.0;
      _liftGoal = 0.0;
      return;
    }
    if ((_ctrl.value - target).abs() < 0.0005 && velocity.abs() < 0.01) {
      _ctrl.value = target;
      _setLift(0.0);
      return;
    }
    _setLift((_ctrl.value - target).abs() < 0.35 ? 0.0 : 1.0);
    _ctrl.animateWith(SpringSimulation(
      NiriSpring.view,
      _ctrl.value,
      target,
      velocity.clamp(-10.0, 10.0),
      tolerance: NiriSpring.tolerance,
    ));
  }

  /// Displayed position for an unconstrained finger-space position.
  double _resist(double raw) {
    if (raw < 0.0) return NiriSpring.rubberBand(raw);
    if (raw > _maxIdx) return _maxIdx + NiriSpring.rubberBand(raw - _maxIdx);
    return raw;
  }

  double _unresist(double shown) {
    if (shown < 0.0) return NiriSpring.inverseRubberBand(shown);
    if (shown > _maxIdx) {
      return _maxIdx + NiriSpring.inverseRubberBand(shown - _maxIdx);
    }
    return shown;
  }

  void _onDragStart(DragStartDetails details) {
    if (!widget.swipeEnabled) return;
    _dragging = true;
    _ctrl.stop(canceled: false);
    _dragRaw = _unresist(_ctrl.value);
    _setLift(1.0);
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!_dragging || width <= 0) return;
    final dx = details.primaryDelta ?? 0.0;
    _dragRaw = (_dragRaw - dx / width).clamp(-0.8, _maxIdx + 0.8);
    _ctrl.value = _resist(_dragRaw);
  }

  void _onDragEnd(DragEndDetails details, double width) {
    if (!_dragging) return;
    _dragging = false;
    final maxIdx = widget.children.length - 1;
    final pxPerSec = details.primaryVelocity ?? 0.0;
    final unitVelocity = width > 0 ? -pxPerSec / width : 0.0;
    final pos = _ctrl.value;

    // Flick → neighbour in the flick direction; slow release → velocity
    // projection to the nearest tab. Never skips more than one tab.
    int target;
    if (pxPerSec.abs() > 300.0) {
      target = pxPerSec < 0
          ? (pos.floor() + 1).clamp(0, maxIdx)
          : (pos.ceil() - 1).clamp(0, maxIdx);
    } else {
      final projected = pos + unitVelocity * 0.16;
      target = projected.round().clamp(0, maxIdx);
    }

    _springTo(target.toDouble(), velocity: unitVelocity);
    if (target != widget.index) {
      HapticFeedback.selectionClick();
      widget.onIndexChanged(target);
    }
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _springTo(widget.index.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    // Stable RepaintBoundary per tab, created once per build (NOT per frame).
    final wrappedChildren = List<Widget>.generate(
      widget.children.length,
      (i) => RepaintBoundary(child: widget.children[i]),
      growable: false,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: widget.swipeEnabled ? _onDragStart : null,
          onHorizontalDragUpdate:
              widget.swipeEnabled ? (d) => _onDragUpdate(d, width) : null,
          onHorizontalDragEnd:
              widget.swipeEnabled ? (d) => _onDragEnd(d, width) : null,
          onHorizontalDragCancel: widget.swipeEnabled ? _onDragCancel : null,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _frame,
              builder: (context, _) {
                final pos = _ctrl.value;
                final lift = _lift.value.clamp(0.0, 1.0);
                final gutter = NiriViewportStrip.gutter * lift;
                final radius = NiriViewportStrip.radius * lift;

                return Stack(
                  fit: StackFit.expand,
                  children: List.generate(wrappedChildren.length, (i) {
                    final delta = i - pos;
                    final dist = delta.abs().clamp(0.0, 1.0);
                    final visible = delta.abs() < 1.0;
                    // Active column stays near 1.0; neighbours sit a bit deeper.
                    final scale = 1.0 -
                        NiriViewportStrip.depth * lift * (0.35 + 0.65 * dist);

                    // Widget TYPES below are identical every frame: only values
                    // change, so the page element is never re-mounted.
                    return Offstage(
                      offstage: !visible,
                      child: IgnorePointer(
                        ignoring: dist > 0.15,
                        child: Transform.translate(
                          offset: Offset(delta * (width + gutter), 0),
                          child: Transform.scale(
                            scale: scale,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(radius),
                              clipBehavior: radius > 0.25
                                  ? Clip.antiAlias
                                  : Clip.none,
                              child: wrappedChildren[i],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
