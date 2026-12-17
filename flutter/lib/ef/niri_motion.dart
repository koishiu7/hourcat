import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// EndShift v4.4 · Mobile-Calibrated Fluid Physics Engine
///
/// Synthesizes three proven motion paradigms for 90/120Hz Android touchscreens:
/// 1. **Niri compositor**: continuous horizontal strip, immediate input action,
///    floating column separation during pan, and tight settling epsilon.
/// 2. **Apple iOS Fluid Interfaces (WWDC 2018)**: soft mobile-ergonomic spring
///    response (`0.32s–0.38s`, NOT stiff desktop `k=800`), non-linear rubber-band
///    boundary feedback (`pow(x, 0.7)`), depth scaling, and velocity projection.
/// 3. **Android Material 3 Expressive**: spatial-vs-effects damping split
///    (gentle elastic give on spatial indicators, critically damped on opacity)
///    + zero-rebuild `RepaintBoundary` compositing for locked 120fps.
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
  /// Weighty, velvety glass-on-ice glide instead of twitchy desktop snap.
  static final SpringDescription view =
      fromParams(280.0, dampingRatio: 0.92);

  /// Detail overlay drill-down & swipe-to-return (`response ≈ 0.35s`, `zeta = 0.94`).
  /// Matches iOS interactive navigation feel with silky deceleration tail.
  static final SpringDescription overlay =
      fromParams(320.0, dampingRatio: 0.94);

  /// Tactile spatial indicators & bottom bar pill (`k = 380`, `zeta = 0.82`).
  /// Matches Android Material 3 Expressive `defaultSpatialSpec`.
  static final SpringDescription snappy =
      fromParams(380.0, dampingRatio: 0.82);

  /// Tight settling tolerance (mirrors niri's `epsilon = 0.0001` anti-jump rule).
  static const Tolerance tolerance = Tolerance(
    distance: 0.0002,
    velocity: 0.0002,
  );

  /// Apple WWDC 2018 non-linear rubber-band curve (`pow(d, 0.7)`).
  /// Communicates a soft physical boundary instead of a dead wall.
  static double rubberBand(double overscroll, {double maxPull = 0.24}) {
    if (overscroll == 0.0) return 0.0;
    final sign = overscroll.sign;
    final mag = overscroll.abs();
    final curved = math.pow(mag * 100.0, 0.7) / 100.0;
    return sign * curved.clamp(0.0, maxPull);
  }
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

/// Instant tactile touch-down feedback (iOS / Material 3 Expressive).
/// Yields softly (`scale 0.96`) the millisecond a finger lands, then springs back.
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

class _EfPressScaleState extends State<EfPressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Mobile-calibrated Niri + iOS horizontal viewport strip for the 4 top-level tabs.
///
/// Key smoothness upgrades over v4.3:
/// - Soft mobile spring (`k=280, zeta=0.92`) with velocity-preserving mid-flight retargeting.
/// - Floating column breathing during pan: pages gently separate with a 12px spatial gap,
///   subtle `1.0 → 0.974` depth scale, and `0 → 12px` corner rounding while moving,
///   then flatten crisply back to full-bleed at rest.
/// - Non-linear Apple WWDC `pow(x, 0.7)` rubber-banding at strip edges.
/// - Zero child widget rebuilds during 120Hz animation ticks (`RepaintBoundary` isolation).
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
  double _rawOverscroll = 0.0;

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
    final clampedV = velocity.clamp(-10.0, 10.0);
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
    _rawOverscroll = 0.0;
    _ctrl.stop(canceled: false);
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!_dragging || width <= 0) return;
    final dx = details.primaryDelta ?? 0.0;
    final maxIdx = (widget.children.length - 1).toDouble();
    final deltaPages = -dx / width;

    // Non-linear Apple rubber-banding past edges 0 and N-1
    if (_ctrl.value <= 0 && (_rawOverscroll < 0 || deltaPages < 0)) {
      _rawOverscroll = (_rawOverscroll + deltaPages).clamp(-0.6, 0.0);
      _ctrl.value = NiriSpring.rubberBand(_rawOverscroll);
      return;
    }
    if (_ctrl.value >= maxIdx && (_rawOverscroll > 0 || deltaPages > 0)) {
      _rawOverscroll = (_rawOverscroll + deltaPages).clamp(0.0, 0.6);
      _ctrl.value = maxIdx + NiriSpring.rubberBand(_rawOverscroll);
      return;
    }

    _rawOverscroll = 0.0;
    _ctrl.value = (_ctrl.value + deltaPages).clamp(0.0, maxIdx);
  }

  void _onDragEnd(DragEndDetails details, double width) {
    if (!_dragging) return;
    _dragging = false;
    _rawOverscroll = 0.0;
    final maxIdx = widget.children.length - 1;
    final pxPerSec = details.primaryVelocity ?? 0.0;
    final unitVelocity = width > 0 ? -pxPerSec / width : 0.0;

    // Apple-style momentum projection: feels effortless on both gentle flicks
    // and slow deliberate drags.
    int target;
    if (pxPerSec.abs() > 300.0) {
      target = pxPerSec < 0
          ? (_ctrl.value.floor() + 1).clamp(0, maxIdx)
          : (_ctrl.value.ceil() - 1).clamp(0, maxIdx);
    } else {
      final projected = _ctrl.value + unitVelocity * 0.16;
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
    _rawOverscroll = 0.0;
    _springTo(widget.index.toDouble(), velocity: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    // Wrap each tab in a stable RepaintBoundary once per build (NOT per frame).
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
                // Floating column separation factor: 0.0 at rest, peaks smoothly mid-glide
                final frac = (pos - pos.round()).abs();
                final motionLift = (frac * 2.0).clamp(0.0, 1.0);
                final gutter = 12.0 * motionLift;

                return Stack(
                  fit: StackFit.expand,
                  children: List.generate(wrappedChildren.length, (i) {
                    final delta = i - pos;
                    final visible = delta.abs() < 1.12;
                    final dist = delta.abs().clamp(0.0, 1.0);
                    // Subtle spatial depth breathing: active stays ~1.0, moving glides to 0.974
                    final scale = 1.0 - (0.026 * motionLift * (0.35 + 0.65 * dist));
                    final radius = 12.0 * motionLift;

                    return Offstage(
                      offstage: !visible,
                      child: IgnorePointer(
                        ignoring: dist > 0.15,
                        child: Transform.translate(
                          offset: Offset(delta * (width + gutter), 0),
                          child: Transform.scale(
                            scale: scale,
                            child: radius > 0.25
                                ? ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(radius),
                                    child: wrappedChildren[i],
                                  )
                                : wrappedChildren[i],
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
