import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../ef/tokens.dart';
import '../ef/niri_motion.dart';

/// EndShift v4.4 · 边角探索子模块元数据
class EfHubModuleSpec {
  final int id;
  final String code;
  final String shortLabel;
  final String fullTitle;

  const EfHubModuleSpec({
    required this.id,
    required this.code,
    required this.shortLabel,
    required this.fullTitle,
  });
}

/// EndShift v4.4 · 类 iOS + Android 预测性返回 + Niri 弹簧双层外壳
/// - 120Hz 零重建架构：底层 `hubBody` 与顶层 `moduleBuilder` 均缓存于 `AnimatedBuilder`
///   之外并用 `RepaintBoundary` 隔离，滑动过程中绝不在每帧重建子页面。
/// - 空间景深呼吸：底层主屏随手势做 `-14%` 视差 + `1.0 → 0.962` 退后缩放 + 柔和暗幕；
///   顶层浮层拖拽时自动浮现 `0 → 18px` 左侧圆角与轻微剥离缩放，松手将真实指尖速度
///   直接移交移动端调校的 `NiriSpring.overlay`（`k=320, ζ=0.94`）平滑归位。
class EfHubShell extends StatefulWidget {
  final int activeModule;
  final String hubTitle;
  final String backLabel;
  final List<EfHubModuleSpec> modules;
  final ValueChanged<int> onSelectModule;
  final Widget hubBody;
  final Widget Function(int module) moduleBuilder;

  const EfHubShell({
    super.key,
    required this.activeModule,
    required this.hubTitle,
    required this.backLabel,
    required this.modules,
    required this.onSelectModule,
    required this.hubBody,
    required this.moduleBuilder,
  });

  @override
  State<EfHubShell> createState() => _EfHubShellState();
}

class _EfHubShellState extends State<EfHubShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _renderedModule = 0;
  int _siblingDir = 1;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _renderedModule = widget.activeModule;
    _ctrl = AnimationController.unbounded(
      vsync: this,
      value: widget.activeModule == 0 ? 0.0 : 1.0,
    );
    _ctrl.addStatusListener((status) {
      if ((status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed) &&
          mounted) {
        if (widget.activeModule == 0 &&
            _ctrl.value <= 0.002 &&
            _renderedModule != 0) {
          setState(() => _renderedModule = 0);
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant EfHubShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeModule != oldWidget.activeModule) {
      if (widget.activeModule != 0) {
        if (oldWidget.activeModule != 0) {
          final oldIdx =
              widget.modules.indexWhere((m) => m.id == oldWidget.activeModule);
          final newIdx =
              widget.modules.indexWhere((m) => m.id == widget.activeModule);
          _siblingDir = (newIdx >= oldIdx) ? 1 : -1;
        }
        _renderedModule = widget.activeModule;
        if (!_dragging && _ctrl.value < 0.999) {
          _springTo(1.0, velocity: _ctrl.velocity);
        }
      } else {
        if (!_dragging && _ctrl.value > 0.001) {
          _springTo(0.0, velocity: _ctrl.velocity);
        } else if (!_dragging) {
          _renderedModule = 0;
        }
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _springTo(double target, {double velocity = 0.0}) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reducedMotion) {
      _ctrl.value = target;
      if (target == 0.0 && widget.activeModule == 0 && mounted) {
        setState(() => _renderedModule = 0);
      }
      return;
    }
    final clampedV = velocity.clamp(-12.0, 12.0);
    final sim = SpringSimulation(
      NiriSpring.overlay,
      _ctrl.value,
      target,
      clampedV,
      tolerance: NiriSpring.tolerance,
    );
    _ctrl.animateWith(sim);
  }

  void _triggerBack() {
    if (widget.activeModule != 0) {
      HapticFeedback.selectionClick();
      widget.onSelectModule(0);
    } else if (_ctrl.value > 0.001) {
      _springTo(0.0, velocity: _ctrl.velocity);
    }
  }

  void _handleDragStart(DragStartDetails details) {
    if (_renderedModule == 0) return;
    _dragging = true;
    _ctrl.stop(canceled: false);
  }

  void _handleDragUpdate(DragUpdateDetails details, double width) {
    if (!_dragging || width <= 0) return;
    final dx = details.primaryDelta ?? 0.0;
    // 向右拖动减小 _ctrl.value（浮层右滑剥离，底层主屏由远及近回弹）
    final next = (_ctrl.value - dx / width).clamp(0.0, 1.0);
    _ctrl.value = next;
  }

  void _handleDragEnd(DragEndDetails details, double width) {
    if (!_dragging) return;
    _dragging = false;
    final pxPerSec = details.primaryVelocity ?? 0.0;
    final unitVelocity = width > 0 ? -pxPerSec / width : 0.0;
    // iOS 速度投影预测：轻甩或拖过 35% 即流畅退出
    final projected = _ctrl.value + unitVelocity * 0.16;

    if (pxPerSec > 320.0 || projected < 0.65) {
      HapticFeedback.selectionClick();
      _springTo(0.0, velocity: unitVelocity);
      if (widget.activeModule != 0) {
        widget.onSelectModule(0);
      }
    } else {
      _springTo(1.0, velocity: unitVelocity);
    }
  }

  void _handleDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _springTo(1.0, velocity: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);

    // 关键 120Hz 优化：在 AnimatedBuilder 外部构建静态子树，动画帧只更新 Transform/Clip，零重建！
    final staticHubLayer = RepaintBoundary(child: widget.hubBody);
    final staticOverlayContent = _renderedModule == 0
        ? null
        : RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(color: pal.paper),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildDetailCommandBar(pal),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: Ef.d(
                        context,
                        const Duration(milliseconds: 240),
                      ),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeOutQuad,
                      transitionBuilder: (child, anim) {
                        final isIncoming =
                            child.key == ValueKey<int>(_renderedModule);
                        final offsetTween = Tween<Offset>(
                          begin: Offset(
                            isIncoming
                                ? 0.07 * _siblingDir
                                : -0.05 * _siblingDir,
                            0,
                          ),
                          end: Offset.zero,
                        );
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: offsetTween.animate(anim),
                            child: child,
                          ),
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey<int>(_renderedModule),
                        child: widget.moduleBuilder(_renderedModule),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

    return PopScope(
      canPop: widget.activeModule == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.activeModule != 0) {
          _triggerBack();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value.clamp(0.0, 1.0);
              final showOverlay = staticOverlayContent != null &&
                  (t > 0.001 || widget.activeModule != 0);
              // 底层景深：退后微缩 1.0 → 0.962 + -14% 视差
              final bgScale = 1.0 - (0.038 * t);
              // 顶层剥离感：拖拽离开全屏边缘时浮现柔和左圆角与微缩
              final peel = (1.0 - t).clamp(0.0, 1.0);
              final overlayRadius = 18.0 * (peel * 2.2).clamp(0.0, 1.0);
              final overlayScale = 1.0 - (0.018 * peel);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // 底层：完整主屏常驻（景深缩放 + 视差 + 暗幕）
                  IgnorePointer(
                    ignoring: t > 0.02,
                    child: Transform.translate(
                      offset: Offset(-0.14 * width * t, 0),
                      child: Transform.scale(
                        scale: bgScale,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            staticHubLayer,
                            if (t > 0.001)
                              ColoredBox(
                                color: Colors.black.withValues(
                                    alpha: (0.36 * t).clamp(0.0, 0.36)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 顶层：详情浮层（圆角呼吸 + 速度移交弹簧右滑返回）
                  if (showOverlay)
                    Transform.translate(
                      offset: Offset(width * peel, 0),
                      child: Transform.scale(
                        scale: overlayScale,
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragStart: _handleDragStart,
                          onHorizontalDragUpdate: (d) =>
                              _handleDragUpdate(d, width),
                          onHorizontalDragEnd: (d) => _handleDragEnd(d, width),
                          onHorizontalDragCancel: _handleDragCancel,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: overlayRadius > 0.5
                                  ? BorderRadius.horizontal(
                                      left: Radius.circular(overlayRadius),
                                    )
                                  : null,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: (0.38 * t).clamp(0.0, 0.38)),
                                  blurRadius: 24,
                                  offset: const Offset(-6, 0),
                                ),
                              ],
                            ),
                            child: overlayRadius > 0.5
                                ? ClipRRect(
                                    borderRadius: BorderRadius.horizontal(
                                      left: Radius.circular(overlayRadius),
                                    ),
                                    child: staticOverlayContent,
                                  )
                                : staticOverlayContent,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDetailCommandBar(EndShiftColors pal) {
    return Container(
      height: 44,
      color: Ef.commandBar,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          EfPressScale(
            onTap: _triggerBack,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back_sharp,
                    size: 16,
                    color: pal.signal,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    widget.backLabel,
                    style: EfMono.tag(
                      10.5,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 18, color: Colors.white24),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: widget.modules.map((m) {
                  final active = m.id == _renderedModule;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: EfPressScale(
                      onTap: () {
                        if (!active) {
                          HapticFeedback.selectionClick();
                          widget.onSelectModule(m.id);
                        }
                      },
                      child: AnimatedContainer(
                        duration: Ef.d(
                          context,
                          const Duration(milliseconds: 200),
                        ),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: active ? pal.signal : Colors.white10,
                          border: Border.all(
                            color: active ? pal.signal : Colors.white24,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              m.code,
                              style: EfMono.tag(
                                9,
                                weight: FontWeight.w900,
                                color: active ? pal.onSignal : pal.signal,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              m.shortLabel,
                              style: EfMono.tag(
                                9.5,
                                weight: FontWeight.w800,
                                color: active ? pal.onSignal : Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// EndShift v4.4 · 边角探索锚点（内置按下微缩反馈，触指即响应）
class EfCornerAnchor extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool accent;

  const EfCornerAnchor({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final bg = accent ? pal.signal : pal.panel;
    final fg = accent ? pal.onSignal : pal.ink;
    final border = accent ? pal.signal : pal.rule;

    return EfPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: fg),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EfMono.tag(
                10,
                weight: FontWeight.w800,
                color: fg,
              ),
            ),
            if (icon == null) ...[
              const SizedBox(width: 3),
              Icon(Icons.north_east_sharp, size: 11, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

/// EndShift v4.4 · 日期进度标尺预算条（实时对比消费进度 vs 当月已过天数标尺）
class EfPaceBudgetBar extends StatelessWidget {
  final double usageRatio;
  final double dayPaceRatio;
  final Color fillColor;
  final EndShiftColors pal;

  const EfPaceBudgetBar({
    super.key,
    required this.usageRatio,
    required this.dayPaceRatio,
    required this.fillColor,
    required this.pal,
  });

  @override
  Widget build(BuildContext context) {
    final clampedUsage = usageRatio.clamp(0.0, 1.0);
    final clampedPace = dayPaceRatio.clamp(0.02, 0.98);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final markerLeft = (w * clampedPace - 1.0).clamp(0.0, w - 2.0);
        return SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 6,
                width: w,
                color: pal.subPanel,
              ),
              Container(
                height: 6,
                width: w * clampedUsage,
                color: fillColor,
              ),
              Positioned(
                left: markerLeft,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  color: pal.ink,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
