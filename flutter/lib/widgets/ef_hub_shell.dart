import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../ef/marks.dart';
import '../ef/tokens.dart';
import 'endfield_widgets.dart';

/// EndShift v4.1 · 终末地模块化中枢壳层
/// 1. PopScope 拦截 Android 系统返回手势/物理返回键 -> 平滑退回中枢首页（不误退 App）
/// 2. 交互式右滑返回（实时跟手位移动画 + 左侧切角回退拉条 + 触觉棘轮反馈 + 与纵向列表零冲突）
/// 3. 终末地深炭黑常驻指令栏（Light/Dark 双主题统一深色 `#161616` + 酸黄当前区锚块 + `[01]–[04]` 兄弟模块一键切换）
/// 4. 非对称机械转场（入场 `Ef.snap` 260ms / 退场 `Ef.mech` 190ms）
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

class EfHubShell extends StatefulWidget {
  final int activeModule; // 0 = Hub Index, 1..N = Sub-modules
  final String hubTitle;
  final String backLabel;
  final List<EfHubModuleSpec> modules;
  final ValueChanged<int> onSelectModule;
  final Widget hubBody;
  final Widget Function(int moduleId) moduleBuilder;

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
  late final AnimationController _dragCtrl;
  bool _isDragging = false;
  bool _thresholdCrossed = false;
  double _dragDistance = 0.0;

  @override
  void initState() {
    super.initState();
    _dragCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 0.0,
    );
  }

  @override
  void dispose() {
    _dragCtrl.dispose();
    super.dispose();
  }

  void _returnToHub() {
    if (widget.activeModule == 0) return;
    HapticFeedback.selectionClick();
    _dragCtrl.value = 0.0;
    _isDragging = false;
    _thresholdCrossed = false;
    widget.onSelectModule(0);
  }

  void _onDragStart(DragStartDetails details) {
    if (widget.activeModule == 0) return;
    _isDragging = true;
    _thresholdCrossed = false;
    _dragDistance = 0.0;
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (!_isDragging || widget.activeModule == 0 || width <= 0) return;
    final dx = details.primaryDelta ?? 0.0;
    _dragDistance = (_dragDistance + dx).clamp(0.0, width);
    final progress = (_dragDistance / width).clamp(0.0, 1.0);
    _dragCtrl.value = progress;

    if (progress >= 0.28 && !_thresholdCrossed) {
      _thresholdCrossed = true;
      HapticFeedback.selectionClick();
    } else if (progress < 0.25 && _thresholdCrossed) {
      _thresholdCrossed = false;
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_isDragging || widget.activeModule == 0) return;
    _isDragging = false;
    final velocity = details.primaryVelocity ?? 0.0;
    final shouldPop = _dragCtrl.value >= 0.28 || velocity >= 520.0;
    if (shouldPop) {
      _dragCtrl
          .animateTo(1.0,
              duration: const Duration(milliseconds: 150), curve: Ef.mech)
          .whenComplete(() {
        if (!mounted) return;
        _returnToHub();
      });
    } else {
      _dragCtrl.animateTo(0.0,
          duration: const Duration(milliseconds: 200), curve: Ef.snap);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final inSub = widget.activeModule != 0;

    return PopScope(
      canPop: !inSub,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _returnToHub();
      },
      child: Scaffold(
        backgroundColor: pal.paper,
        body: EfStageBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const EfTriStrip(height: 3),
                if (inSub) _buildEndfieldCommandBar(pal),
                Expanded(
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final w = constraints.maxWidth;
                      return AnimatedSwitcher(
                        duration: Ef.d(context, const Duration(milliseconds: 260)),
                        reverseDuration:
                            Ef.d(context, const Duration(milliseconds: 190)),
                        switchInCurve: Ef.snap,
                        switchOutCurve: Ef.mech,
                        layoutBuilder: (currentChild, previousChildren) {
                          return Stack(
                            fit: StackFit.expand,
                            alignment: Alignment.topLeft,
                            children: [
                              ...previousChildren,
                              ?currentChild,
                            ],
                          );
                        },
                        transitionBuilder: (child, anim) {
                          final isHub = child.key == const ValueKey('hub_0');
                          final offsetTween = isHub
                              ? Tween<Offset>(
                                  begin: const Offset(-0.08, 0),
                                  end: Offset.zero,
                                )
                              : Tween<Offset>(
                                  begin: const Offset(0.14, 0),
                                  end: Offset.zero,
                                );
                          return SlideTransition(
                            position: anim.drive(offsetTween),
                            child: FadeTransition(
                              opacity: anim,
                              child: child,
                            ),
                          );
                        },
                        child: !inSub
                            ? KeyedSubtree(
                                key: const ValueKey('hub_0'),
                                child: widget.hubBody,
                              )
                            : KeyedSubtree(
                                key: ValueKey('mod_${widget.activeModule}'),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onHorizontalDragStart: _onDragStart,
                                  onHorizontalDragUpdate: (d) =>
                                      _onDragUpdate(d, w),
                                  onHorizontalDragEnd: _onDragEnd,
                                  onHorizontalDragCancel: () {
                                    _isDragging = false;
                                    _dragCtrl.animateTo(0.0,
                                        duration:
                                            const Duration(milliseconds: 180),
                                        curve: Ef.snap);
                                  },
                                  child: AnimatedBuilder(
                                    animation: _dragCtrl,
                                    builder: (_, child) {
                                      final v = _dragCtrl.value;
                                      return Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          if (v > 0.005)
                                            IgnorePointer(
                                              child: Container(
                                                color: Colors.black.withValues(
                                                    alpha: 0.18 * (1.0 - v)),
                                              ),
                                            ),
                                          Transform.translate(
                                            offset: Offset(v * w * 0.72, 0),
                                            child: child,
                                          ),
                                          if (v > 0.02)
                                            Positioned(
                                              left: 0,
                                              top: constraints.maxHeight * 0.42,
                                              child: IgnorePointer(
                                                child: Opacity(
                                                  opacity:
                                                      (v * 3.2).clamp(0.0, 1.0),
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 8,
                                                    ),
                                                    decoration: ShapeDecoration(
                                                      color: v >= 0.28
                                                          ? pal.signal
                                                          : Ef.commandBar,
                                                      shape: efCut(
                                                          tr: Ef.cutSmall,
                                                          br: Ef.cutSmall),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .keyboard_double_arrow_left_sharp,
                                                          size: 14,
                                                          color: v >= 0.28
                                                              ? pal.onSignal
                                                              : Colors.white,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          widget.backLabel,
                                                          style: EfMono.tag(
                                                            10,
                                                            weight:
                                                                FontWeight.w800,
                                                            color: v >= 0.28
                                                                ? pal.onSignal
                                                                : Colors.white,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                    child: widget
                                        .moduleBuilder(widget.activeModule),
                                  ),
                                ),
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 终末地常驻深色指令栏（Light / Dark 均为 `#161616` 深炭黑底 + 酸黄当前区锚块 + 兄弟模块快切）
  Widget _buildEndfieldCommandBar(EndShiftColors pal) {
    final activeSpec = widget.modules.firstWhere(
      (m) => m.id == widget.activeModule,
      orElse: () => widget.modules.first,
    );

    return Container(
      color: Ef.commandBar,
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _returnToHub,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: ShapeDecoration(
                    color: const Color(0xFF28292C),
                    shape: efCut(
                      br: 6,
                      side: const BorderSide(color: Color(0xFF45474C)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.arrow_back_sharp,
                          size: 13, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        widget.backLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: ShapeDecoration(
                  color: pal.signal,
                  shape: efCut(br: 5),
                ),
                child: Text(
                  activeSpec.code,
                  style: EfMono.tag(
                    10,
                    weight: FontWeight.w900,
                    color: pal.onSignal,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  activeSpec.fullTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              // 右滑返回提示徽章
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swipe_right_alt_sharp,
                      size: 13, color: Colors.white.withValues(alpha: 0.55)),
                  const SizedBox(width: 2),
                  Text(
                    'SWIPE',
                    style: EfMono.tag(
                      8.5,
                      weight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 兄弟模块一键横切条（无需先回首页）
          Row(
            children: widget.modules.map((m) {
              final selected = m.id == widget.activeModule;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!selected) {
                      HapticFeedback.selectionClick();
                      widget.onSelectModule(m.id);
                    }
                  },
                  child: Container(
                    margin: EdgeInsets.only(
                        right: m.id == widget.modules.last.id ? 0 : 4),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? pal.signal
                          : const Color(0xFF222326),
                      border: Border.all(
                        color: selected
                            ? pal.signal
                            : const Color(0xFF3A3C40),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      m.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                        color: selected
                            ? pal.onSignal
                            : Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// 终末地工业切角模块瓷砖：切角 = 可交互、墨黑 No.0X 编号块、克制单亮色、按压棘轮反馈
class EfChamferModuleTile extends StatefulWidget {
  final EndShiftColors pal;
  final String code;
  final IconData icon;
  final String title;
  final String subtitle;
  final String metric;
  final bool highlightAction; // 仅主推/待处理项使用酸黄锚点，严控彩虹杂色
  final VoidCallback onTap;

  const EfChamferModuleTile({
    super.key,
    required this.pal,
    required this.code,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.metric,
    this.highlightAction = false,
    required this.onTap,
  });

  @override
  State<EfChamferModuleTile> createState() => _EfChamferModuleTileState();
}

class _EfChamferModuleTileState extends State<EfChamferModuleTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pal = widget.pal;
    final traceColor = widget.highlightAction
        ? pal.signal
        : (pal.isDark ? pal.signal : pal.ink);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: Ef.press,
        curve: Ef.mech,
        transform: _pressed
            ? Matrix4.translationValues(0, 1.5, 0)
            : Matrix4.identity(),
        decoration: ShapeDecoration(
          color: _pressed ? pal.subPanel : pal.panel,
          shape: efCut(
            br: 14,
            side: BorderSide(
              color: _pressed ? pal.ink : pal.rule,
              width: 1.0,
            ),
          ),
        ),
        child: Stack(
          children: [
            // 顶部细长示踪条（浅色墨黑 / 深色酸黄 / 高亮态酸黄）
            Positioned(
              left: 0,
              top: 0,
              width: 44,
              height: 3,
              child: ColoredBox(color: traceColor),
            ),
            // 右上角微弱 45° 工业斜线纹理区
            const Positioned(
              right: 0,
              top: 0,
              width: 34,
              height: 22,
              child: EfHatch(spacing: 7.5),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: ShapeDecoration(
                          color: widget.highlightAction
                              ? pal.signal
                              : (pal.isDark ? const Color(0xFF33353A) : pal.ink),
                          shape: efCut(br: 4),
                        ),
                        child: Text(
                          'No.${widget.code}',
                          style: EfMono.tag(
                            9.5,
                            weight: FontWeight.w800,
                            color: widget.highlightAction
                                ? pal.onSignal
                                : Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(widget.icon, size: 17, color: pal.ink),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: pal.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: pal.ink2,
                      height: 1.25,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: pal.rule)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.metric,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: EfMono.num(
                              11.5,
                              weight: FontWeight.w800,
                              color: pal.ink,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.north_east_sharp,
                          size: 13,
                          color: pal.ink2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 工业阶梯进度条 + Monarch 风格「本月日期进度标尺（Pace Tick）」
class EfPaceBudgetBar extends StatelessWidget {
  final double usageRatio; // 0.0 .. >1.0
  final double dayPaceRatio; // 0.0 .. 1.0 (当前日期在本月所占比例)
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
    final clampedPace = dayPaceRatio.clamp(0.03, 0.97);

    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final w = constraints.maxWidth;
          final paceX = w * clampedPace;
          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              // 底层轨道
              Container(
                height: 7,
                width: w,
                decoration: BoxDecoration(
                  color: pal.subPanel,
                  border: Border.all(color: pal.rule, width: 0.8),
                ),
              ),
              // 实际消耗进度
              Container(
                height: 7,
                width: w * clampedUsage,
                color: fillColor,
              ),
              // 当日节奏竖标（Pace Tick）
              Positioned(
                left: (paceX - 1).clamp(0.0, w - 2),
                top: 0,
                bottom: 0,
                child: Container(
                  width: 2,
                  color: pal.ink,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
