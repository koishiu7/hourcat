import 'package:flutter/material.dart';
import '../theme.dart';
import '../ef/tokens.dart';

/// EndShift v4.2 · 边角探索子模块元数据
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

/// EndShift v4.2 · 双层视差外壳（主屏常驻底层 -22%→0% 视差 + 详情浮层自带顶栏 1:1 跟手右滑返回）
/// 彻底消除 v4.1 顶栏突然插入导致的 44px 布局跳动与二次动画。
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
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _renderedModule = widget.activeModule;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 220),
      value: widget.activeModule == 0 ? 0.0 : 1.0,
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted) {
        if (widget.activeModule == 0 && _renderedModule != 0) {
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
        _renderedModule = widget.activeModule;
        if (_ctrl.value < 1.0) {
          _ctrl.forward();
        }
      } else {
        if (_ctrl.value > 0.0) {
          _ctrl.reverse();
        } else {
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

  void _triggerBack() {
    if (widget.activeModule != 0) {
      widget.onSelectModule(0);
    } else if (_ctrl.value > 0.0) {
      _ctrl.reverse();
    }
  }

  void _handleDragStart(DragStartDetails details) {
    if (_renderedModule == 0) return;
    _dragging = true;
  }

  void _handleDragUpdate(DragUpdateDetails details, double width) {
    if (!_dragging || width <= 0) return;
    final dx = details.primaryDelta ?? 0.0;
    // 向右拖动减小 _ctrl.value（浮层右滑退出，底层主屏视差滑入）
    final next = (_ctrl.value - dx / width).clamp(0.0, 1.0);
    _ctrl.value = next;
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final velocity = details.primaryVelocity ?? 0.0;
    if (velocity > 420.0 || _ctrl.value < 0.68) {
      _ctrl.reverse();
      if (widget.activeModule != 0) {
        widget.onSelectModule(0);
      }
    } else {
      _ctrl.forward();
    }
  }

  void _handleDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _ctrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);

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
              final t = _dragging
                  ? _ctrl.value
                  : Curves.easeOutCubic.transform(_ctrl.value);
              final showOverlay = _renderedModule != 0 &&
                  (_ctrl.value > 0.001 || widget.activeModule != 0);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // 底层：完整主屏常驻（-22% → 0% 平滑视差 + 轻暗幕，无任何高度跳变）
                  IgnorePointer(
                    ignoring: t > 0.02,
                    child: Transform.translate(
                      offset: Offset(-0.22 * width * t, 0),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          widget.hubBody,
                          if (t > 0.001)
                            ColoredBox(
                              color: Colors.black
                                  .withValues(alpha: (0.34 * t).clamp(0.0, 0.34)),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // 顶层：详情浮层（自带 #161616 工业指挥顶栏 + 1:1 跟手右滑返回）
                  if (showOverlay)
                    Transform.translate(
                      offset: Offset(width * (1.0 - t), 0),
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: _handleDragStart,
                        onHorizontalDragUpdate: (d) =>
                            _handleDragUpdate(d, width),
                        onHorizontalDragEnd: _handleDragEnd,
                        onHorizontalDragCancel: _handleDragCancel,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: pal.paper,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                    alpha: (0.45 * t).clamp(0.0, 0.45)),
                                blurRadius: 18,
                                offset: const Offset(-4, 0),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildDetailCommandBar(pal),
                              Expanded(
                                child: widget.moduleBuilder(_renderedModule),
                              ),
                            ],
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
          GestureDetector(
            behavior: HitTestBehavior.opaque,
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
                    child: GestureDetector(
                      onTap: () => widget.onSelectModule(m.id),
                      child: Container(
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

/// EndShift v4.2 · 边角探索锚点（克制的右上/左下角落胶囊，不抢主屏焦点）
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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

/// EndShift v4.2 · 日期进度标尺预算条（实时对比消费进度 vs 当月已过天数标尺）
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
