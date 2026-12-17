import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// EndShift v4.3 · Niri-Inspired Critically-Damped Spring Motion Engine
///
/// Mirrors niri's Wayland compositor physics:
/// - Critically damped (`damping-ratio = 1.0`, `mass = 1.0`) so motion launches
///   instantly, carries finger velocity seamlessly, and settles with zero bounce.
/// - Tight epsilon (`0.0002`) so animations never micro-snap on the final frame.
/// - Mid-flight velocity-preserving retargeting: rapid tab/module taps bend
///   momentum smoothly instead of restarting from velocity 0.
abstract final class NiriSpring {
  /// Helper: critically damped spring (`c = 2 * zeta * sqrt(k * m)`).
  static SpringDescription criticallyDamped(double stiffness,
      {double mass = 1.0, double dampingRatio = 1.0}) {
    final damping = 2.0 * dampingRatio * math.sqrt(stiffness * mass);
    return SpringDescription(mass: mass, stiffness: stiffness, damping: damping);
  }

  /// Horizontal viewport camera pan (4-tab strip).
  /// Calibrated for 360–430dp mobile widths from niri's `horizontal-view-movement`.
  static final SpringDescription view = criticallyDamped(600.0);

  /// Detail overlay drill-down & interactive swipe-to-return.
  /// Matches niri's default `horizontal-view-movement` (`stiffness=800`, `zeta=1.0`).
  static final SpringDescription overlay = criticallyDamped(780.0);

  /// Crisp micro-transitions & indicator tracking.
  /// Matches niri's default `workspace-switch` (`stiffness=1000`, `zeta=1.0`).
  static final SpringDescription snappy = criticallyDamped(1000.0);

  /// Tight settling tolerance (mirrors niri's `epsilon = 0.0001` anti-jump rule).
  static const Tolerance tolerance = Tolerance(
    distance: 0.0002,
    velocity: 0.0002,
  );
}

/// Global silky scroll behavior using springy deceleration instead of hard clamp.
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

/// Niri-style continuous horizontal viewport strip for top-level terminals.
///
/// Unlike `IndexedStack` (0ms hard cut) or `PageView.animateToPage` (fixed-duration
/// easing curve), `NiriViewportStrip` drives camera position with a true
/// `SpringSimulation`:
/// - Tapping any tab glides smoothly with preserved mid-flight velocity.
/// - Swiping horizontally scrubs 1:1 with finger and hands exact release
///   velocity directly into the spring.
/// - Automatically yields horizontal gestures when `swipeEnabled == false`
///   (e.g. while inside a sub-module so `EfHubShell` owns swipe-to-return).
/// - Exposes live camera position via [positionNotifier] so the bottom bar's
///   active pill tracks the strip continuously at 60/120fps.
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

  @override
  State<NiriViewportStrip> createState() => _NiriViewportStripState();
}

class _NiriViewportStripState extends State<NiriViewportStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController.unbounded(
      vsync: this,
      value: widget.index.toDouble(),
    );
    _ctrl.addListener(_syncNotifier);
    _syncNotifier();
  }

  void _syncNotifier() {
    final notifier = widget.positionNotifier;
    if (notifier != null) {
      final maxIdx = (widget.children.length - 1).toDouble();
      notifier.value = _ctrl.value.clamp(0.0, maxIdx);
    }
  }

  @override
  void didUpdateWidget(covariant NiriViewportStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index && !_dragging) {
      _springTo(widget.index.toDouble(), velocity: _ctrl.velocity);
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_syncNotifier);
    _ctrl.dispose();
    super.dispose();
  }

  void _springTo(double target, {double velocity = 0.0}) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reducedMotion) {
      _ctrl.value = target;
      return;
    }
    if ((_ctrl.value - target).abs() < 0.0005 && velocity.abs() < 0.01) {
      _ctrl.value = target;
      return;
    }
    final clampedV = velocity.clamp(-14.0, 14.0);
    final sim = SpringSimulation(
      NiriSpring.view,
      _ctrl.value,
      target,
      clampedV,
      tolerance: NiriSpring.tolerance,
    );
    _ctrl.animateWith(sim);
  }

  void _onDragStart(DragStartDetails details) {
    if (!widget.swipeEnabled) return;
    _dragging = true;
    _ctrl.stop(canceled: false);
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!_dragging || width <= 0) return;
    final dx = details.primaryDelta ?? 0.0;
    final maxIdx = (widget.children.length - 1).toDouble();
    double deltaPages = -dx / width;
    // Soft rubber-band resistance past strip edges (0 and N-1)
    if ((_ctrl.value <= 0 && deltaPages < 0) ||
        (_ctrl.value >= maxIdx && deltaPages > 0)) {
      deltaPages *= 0.28;
    }
    _ctrl.value = (_ctrl.value + deltaPages).clamp(-0.22, maxIdx + 0.22);
  }

  void _onDragEnd(DragEndDetails details, double width) {
    if (!_dragging) return;
    _dragging = false;
    final maxIdx = widget.children.length - 1;
    final pxPerSec = details.primaryVelocity ?? 0.0;
    final unitVelocity = width > 0 ? -pxPerSec / width : 0.0;

    // Velocity-aware projection: fast flicks advance 1 tab cleanly; gentle drags
    // settle to nearest tab using natural physics momentum.
    int target;
    if (pxPerSec.abs() > 360.0) {
      target = pxPerSec < 0
          ? (_ctrl.value.floor() + 1).clamp(0, maxIdx)
          : (_ctrl.value.ceil() - 1).clamp(0, maxIdx);
    } else {
      final projected = _ctrl.value + unitVelocity * 0.12;
      target = projected.round().clamp(0, maxIdx);
    }

    if (target != widget.index) {
      HapticFeedback.selectionClick();
      widget.onIndexChanged(target);
    }
    _springTo(target.toDouble(), velocity: unitVelocity);
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _springTo(widget.index.toDouble(), velocity: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: widget.swipeEnabled ? _onDragStart : null,
          onHorizontalDragUpdate: widget.swipeEnabled
              ? (d) => _onDragUpdate(d, width)
              : null,
          onHorizontalDragEnd:
              widget.swipeEnabled ? (d) => _onDragEnd(d, width) : null,
          onHorizontalDragCancel: widget.swipeEnabled ? _onDragCancel : null,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final pos = _ctrl.value;
                return Stack(
                  fit: StackFit.expand,
                  children: List.generate(widget.children.length, (i) {
                    final delta = i - pos;
                    final visible = delta.abs() < 1.08;
                    return Offstage(
                      offstage: !visible,
                      child: IgnorePointer(
                        ignoring: delta.abs() > 0.15,
                        child: Transform.translate(
                          offset: Offset(delta * width, 0),
                          child: RepaintBoundary(
                            child: DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(
                                border: delta.abs() > 0.002 && i > 0
                                    ? Border(
                                        left: BorderSide(
                                          color: widget.dividerColor,
                                          width: 1.0,
                                        ),
                                      )
                                    : null,
                              ),
                              child: widget.children[i],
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
