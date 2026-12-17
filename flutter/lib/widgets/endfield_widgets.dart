/// EndShift v3.2 · 终末地瑞士平面工业组件库（替代旧版 seaside_widgets.dart）
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/niri_motion.dart';
import '../ef/tokens.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/i18n.dart';

/// 终末地工业背景舞台：纯纸/炭黑底 + 1px 极细坐标格线 + 淡灰色等高线（Contour）底纹
class EfStageBackground extends StatelessWidget {
  final Widget child;
  const EfStageBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    return ColoredBox(
      color: c.paper,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(
                      painter: _IndustrialGridPainter(gridColor: c.gridLine),
                    ),
                    EfContours(child: const SizedBox.expand()),
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _IndustrialGridPainter extends CustomPainter {
  final Color gridColor;
  const _IndustrialGridPainter({required this.gridColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;
    const step = 32.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _IndustrialGridPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor;
}

/// 普通信息面板：严格俐落直角（BorderRadius.zero）+ 1px 细线边框，不切角
class EfBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showTopAccent;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  const EfBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.showTopAccent = false,
    this.backgroundColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final box = Stack(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: backgroundColor ?? c.panel,
            border: Border.all(color: c.rule, width: 1.0),
          ),
          padding: padding,
          child: child,
        ),
        if (showTopAccent)
          Positioned(
            left: 0,
            top: 0,
            width: 48,
            height: 3,
            child: ColoredBox(color: c.isDark ? c.signal : c.ink),
          ),
      ],
    );

    if (onTap == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: box,
    );
  }
}

enum EfActionStyle { primary, secondary, danger, rest }

/// 语义化切角按钮：仅可点击操作按钮切掉单一下右 45° 角，机械短促按压反馈（无弹跳）
class EfChamferButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final EfActionStyle style;
  final double height;
  final bool expand;

  const EfChamferButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.style = EfActionStyle.secondary,
    this.height = 44,
    this.expand = true,
  });

  @override
  State<EfChamferButton> createState() => _EfChamferButtonState();
}

class _EfChamferButtonState extends State<EfChamferButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final enabled = widget.onTap != null;

    Color bg;
    Color fg;
    Color border;
    switch (widget.style) {
      case EfActionStyle.primary:
        bg = c.signal;
        fg = c.onSignal;
        border = c.signal;
        break;
      case EfActionStyle.danger:
        bg = c.panel;
        fg = c.danger;
        border = c.danger;
        break;
      case EfActionStyle.rest:
        bg = c.restBg;
        fg = c.restAccent;
        border = c.restAccent;
        break;
      case EfActionStyle.secondary:
        bg = c.chip;
        fg = c.ink;
        border = c.rule;
        break;
    }

    if (!enabled) {
      bg = c.chip.withValues(alpha: 0.5);
      fg = c.ink2;
      border = c.rule;
    }

    final shape = efCut(
      br: Ef.cutButton,
      side: BorderSide(color: border, width: 1.0),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onTap?.call();
              }
            : null,
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: efCut(br: Ef.cutButton)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            curve: Ef.mech,
            height: widget.height,
            width: widget.expand ? double.infinity : null,
            decoration: ShapeDecoration(
              color: _pressed
                  ? (widget.style == EfActionStyle.primary
                      ? bg.withValues(alpha: 0.82)
                      : c.signal)
                  : bg,
              shape: shape,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    size: 16,
                    color: _pressed && widget.style != EfActionStyle.primary
                        ? c.onSignal
                        : fg,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EfType.ui(
                      13.5,
                      weight: 700,
                      width: 108,
                      color: _pressed && widget.style != EfActionStyle.primary
                          ? c.onSignal
                          : fg,
                    ),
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

/// 终末地模块标题：纯净单语粗体标题 + 左侧 3px 工业色标（无重复双语与 // 干扰）
class EfSectionHeader extends StatelessWidget {
  final String en;
  final String title;
  final Widget? trailing;

  const EfSectionHeader({
    super.key,
    this.en = '',
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final titleRow = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 3,
          height: 15,
          color: c.isDark ? c.signal : c.ink,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            style: EfType.ui(15.5, weight: 800, color: c.ink, height: 1.2),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    if (trailing == null) return titleRow;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleRow),
        const SizedBox(width: 8),
        trailing!,
      ],
    );
  }
}

/// 分段方块式工时进度条（Stepped Block Progress Bar）：按格跳动，区分标准工时(STD)与加班过载段(OT)
class EfSteppedWorkBar extends StatelessWidget {
  final int normalMinutes;
  final int otMinutes;
  final int targetMinutes;
  final int totalSegments;

  const EfSteppedWorkBar({
    super.key,
    required this.normalMinutes,
    required this.otMinutes,
    this.targetMinutes = 480,
    this.totalSegments = 24,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final stdSlots = (totalSegments * 0.67).round(); // 16 slots for STD
    final otSlots = totalSegments - stdSlots; // 8 slots for OT

    final stdRatio = targetMinutes > 0
        ? (normalMinutes / targetMinutes).clamp(0.0, 1.0)
        : 0.0;
    final filledStd = (stdRatio * stdSlots).floor();

    // Scale OT section to 4 hours (240m) full capacity (or higher if exceeded)
    final otCap = otMinutes > 240 ? otMinutes : 240;
    final otRatio = otMinutes > 0 ? (otMinutes / otCap).clamp(0.0, 1.0) : 0.0;
    final filledOt = otMinutes > 0
        ? (otRatio * otSlots).ceil().clamp(1, otSlots)
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // STD segments
            for (int i = 0; i < stdSlots; i++)
              Expanded(
                child: Container(
                  height: 12,
                  margin: const EdgeInsets.only(right: 2),
                  color: i < filledStd ? c.ink : c.chip,
                ),
              ),
            // Hard divider between STD and OT
            Container(
              width: 2,
              height: 16,
              margin: const EdgeInsets.only(right: 2),
              color: otMinutes > 0 ? c.signal : c.ink2,
            ),
            // OT overload segments
            for (int i = 0; i < otSlots; i++)
              Expanded(
                child: Container(
                  height: 12,
                  margin: EdgeInsets.only(right: i == otSlots - 1 ? 0 : 2),
                  decoration: BoxDecoration(
                    color: i < filledOt ? c.signal : c.chip,
                    border: i < filledOt
                        ? null
                        : Border.all(color: c.rule, width: 0.5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${S.of(context).t('Standard', '标准', '標準')} ${Pay.durationText(normalMinutes)} / ${Pay.durationText(targetMinutes)}',
              style: EfMono.tag(9.5, color: c.ink2, letterSpacing: 0.4),
            ),
            Text(
              otMinutes > 0
                  ? '${S.of(context).t('OT', '加班', '加班')} +${Pay.durationText(otMinutes)}'
                  : '${S.of(context).t('OT', '加班', '加班')} 0h00',
              style: EfMono.tag(
                9.5,
                weight: FontWeight.w800,
                color: otMinutes > 0
                    ? (c.isDark ? c.signal : c.ink)
                    : c.ink2,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 编号数据行（01 / 02 / 03...）：左侧等宽编号 + 标签 + 右侧等宽数值
class EfIndexedRow extends StatelessWidget {
  final int index;
  final String label;
  final String? subtitle;
  final String value;
  final bool highlight;
  final bool isDanger;
  final bool showTopBorder;

  const EfIndexedRow({
    super.key,
    required this.index,
    required this.label,
    required this.value,
    this.subtitle,
    this.highlight = false,
    this.isDanger = false,
    this.showTopBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final idxStr = index.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: showTopBorder
            ? Border(top: BorderSide(color: c.rule, width: 1.0))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 24,
            padding: const EdgeInsets.symmetric(vertical: 2),
            color: highlight ? c.signal : c.chip,
            alignment: Alignment.center,
            child: Text(
              idxStr,
              style: EfMono.tag(
                10,
                weight: FontWeight.w800,
                color: highlight ? c.onSignal : c.ink2,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                    color: isDanger ? c.danger : c.ink,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 10.5, color: c.ink2),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: highlight
                ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                : EdgeInsets.zero,
            color: highlight ? c.signal : null,
            child: Text(
              value,
              style: EfMono.num(
                highlight ? 14.5 : 13.5,
                weight: FontWeight.w800,
                color: highlight
                    ? c.onSignal
                    : isDanger
                        ? c.danger
                        : c.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 严格等宽网格选项组（3 列 / 4 列 / 2 列 / 5 列对齐，杜绝文字长短不一导致的孤立掉行）
class EfOptionGrid<T> extends StatelessWidget {
  final List<(T value, String label)> options;
  final T? selected;
  final int columns;
  final ValueChanged<T> onSelected;
  final double itemHeight;

  const EfOptionGrid({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.columns = 3,
    this.itemHeight = 38,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final rows = <Widget>[];
    for (int i = 0; i < options.length; i += columns) {
      final rowChildren = <Widget>[];
      for (int j = 0; j < columns; j++) {
        final idx = i + j;
        if (idx < options.length) {
          final (val, label) = options[idx];
          final isSel = selected != null && val == selected;
          rowChildren.add(
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Ef.mech,
                  height: itemHeight,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: isSel ? c.signal : c.subPanel,
                    border: Border.all(
                      color: isSel ? c.signal : c.rule,
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                      color: isSel ? c.onSignal : c.ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        } else {
          rowChildren.add(const Expanded(child: SizedBox.shrink()));
        }
        if (j < columns - 1) {
          rowChildren.add(const SizedBox(width: 6));
        }
      }
      rows.add(Row(children: rowChildren));
      if (i + columns < options.length) {
        rows.add(const SizedBox(height: 6));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// 工业风月份切换条
class EfMonthNavigator extends StatelessWidget {
  final AppController controller;
  final bool compact;

  const EfMonthNavigator({
    super.key,
    required this.controller,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final tr = S.of(context);
    final month = controller.state.month;
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final mon = int.parse(parts[1]);
    final isCurrent = month == Pay.monthKey(DateTime.now());

    return Container(
      decoration: BoxDecoration(
        color: c.panel,
        border: Border.all(color: c.rule, width: 1.0),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 5 : 6,
      ),
      child: Row(
        children: [
          _navBtn(c, Icons.chevron_left_sharp, () => controller.shiftMonth(-1)),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  tr.monthTitle(year, mon),
                  style: EfMono.num(
                    compact ? 14 : 15.5,
                    weight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
                if (!isCurrent) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: controller.jumpToCurrentMonth,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      color: c.signal,
                      child: Text(
                        tr.thisMonth,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: c.onSignal,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _navBtn(c, Icons.chevron_right_sharp, () => controller.shiftMonth(1)),
        ],
      ),
    );
  }

  Widget _navBtn(EndShiftColors c, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: compact ? 30 : 34,
        height: compact ? 30 : 34,
        decoration: BoxDecoration(
          color: c.subPanel,
          border: Border.all(color: c.rule, width: 1.0),
        ),
        child: Icon(icon, size: 18, color: c.ink),
      ),
    );
  }
}

/// 强制 24 小时制时间选择器
Future<TimeOfDay?> show24HourTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  return showTimePicker(
    context: context,
    initialTime: initialTime,
    initialEntryMode: TimePickerEntryMode.dial,
    builder: (ctx, child) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
      child: child ?? const SizedBox.shrink(),
    ),
  );
}

/// 通用补记 / 编辑工时记录弹层（终末地工业风，严格 24 小时制）
Future<void> showRecordEditorSheet(
  BuildContext context,
  AppController controller, {
  WorkRecord? record,
  String? initialDate,
}) {
  final c = EndShiftColors.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final now = DateTime.now();
  final fallbackDate = controller.state.month == Pay.monthKey(now)
      ? Pay.dateKey(now)
      : '${controller.state.month}-01';
  final defaultDate = record?.date ?? initialDate ?? fallbackDate;

  final dateCtrl = TextEditingController(text: defaultDate);
  final inCtrl = TextEditingController(
      text: record?.inTime ?? controller.settings.shiftAMIn);
  final outCtrl = TextEditingController(
    text: record != null ? (record.outTime ?? '') : controller.settings.shiftPMOut,
  );
  final breakCtrl = TextEditingController(
    text: '${record?.breakMin ?? Pay.shiftBreakMinutes(controller.settings)}',
  );
  final otStartCtrl = TextEditingController(
    text: _minToHM(record?.otStartMin ?? controller.settings.otStartMin),
  );
  final noteCtrl = TextEditingController(text: record?.note ?? '');
  var dayType = record?.dayType ?? CalendarData.typeOf(defaultDate);
  String? errorMsg;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: NiriTransitions.sheet,
    backgroundColor: c.panel,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: c.rule, width: 1.0),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final pal = EndShiftColors.of(ctx);
          final tr = S.of(ctx);
          final normPreviewDate =
              AppController.normalizeDateKey(dateCtrl.text) ?? defaultDate;
          final previewRec = WorkRecord(
            id: record?.id ?? 'preview',
            date: normPreviewDate,
            inTime: inCtrl.text.trim(),
            outTime: outCtrl.text.trim().isEmpty ? null : outCtrl.text.trim(),
            breakMin: int.tryParse(breakCtrl.text) ?? 0,
            otStartMin: Pay.toMinutes(otStartCtrl.text),
            dayType: dayType,
          );
          final preview = previewRec.outTime != null &&
                  Pay.toMinutes(previewRec.inTime) != null &&
                  Pay.toMinutes(previewRec.outTime) != null
              ? Pay.calcRecord(
                  previewRec,
                  controller.settings,
                  dayTypeResolver: CalendarData.typeOf,
                )
              : null;

          Future<void> pickDate() async {
            final init = DateTime.tryParse(normPreviewDate) ?? DateTime.now();
            final picked = await showDatePicker(
              context: ctx,
              initialDate: init,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (picked != null) {
              final dKey = Pay.dateKey(picked);
              setModalState(() {
                dateCtrl.text = dKey;
                dayType = CalendarData.typeOf(dKey);
                errorMsg = null;
              });
            }
          }

          Future<void> pickTime(TextEditingController target, int fallbackMin) async {
            final mins = Pay.toMinutes(target.text) ?? fallbackMin;
            final picked = await show24HourTimePicker(
              ctx,
              initialTime: TimeOfDay(hour: (mins ~/ 60) % 24, minute: mins % 60),
            );
            if (picked != null) {
              setModalState(() {
                target.text = '${Pay.pad2(picked.hour)}:${Pay.pad2(picked.minute)}';
                errorMsg = null;
              });
            }
          }

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 12,
                      child: EfHatch(
                        child: Center(
                          child: Container(width: 40, height: 3, color: pal.ink),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    EfSectionHeader(
                                            title: record == null ? tr.sheetAddTitle : tr.sheetEditTitle,
                      trailing: IconButton(
                        icon: Icon(Icons.close_sharp, color: pal.ink2),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _editorField(
                      pal,
                      tr.fieldDate,
                      dateCtrl,
                      hint: 'YYYY-MM-DD',
                      suffixIcon: Icons.calendar_today_outlined,
                      onSuffixTap: pickDate,
                      onChanged: (_) => setModalState(() => errorMsg = null),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _editorField(
                            pal,
                            tr.fieldClockIn,
                            inCtrl,
                            hint: '07:50',
                            suffixIcon: Icons.access_time_sharp,
                            onSuffixTap: () => pickTime(inCtrl, 7 * 60 + 50),
                            onChanged: (_) => setModalState(() => errorMsg = null),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _editorField(
                            pal,
                            tr.fieldClockOut,
                            outCtrl,
                            hint: '21:00',
                            suffixIcon: Icons.access_time_sharp,
                            onSuffixTap: () => pickTime(outCtrl, 17 * 60 + 20),
                            onChanged: (_) => setModalState(() => errorMsg = null),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _editorField(
                            pal,
                            tr.fieldBreak,
                            breakCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setModalState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _editorField(
                            pal,
                            tr.fieldOtStart,
                            otStartCtrl,
                            hint: '18:00',
                            suffixIcon: Icons.schedule_sharp,
                            onSuffixTap: () => pickTime(otStartCtrl, 18 * 60),
                            onChanged: (_) => setModalState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _editorField(pal, tr.fieldNote, noteCtrl, hint: tr.fieldNoteHint),
                    const SizedBox(height: 12),
                    EfOptionGrid<int>(
                      columns: 3,
                      itemHeight: 34,
                      selected: null,
                      options: [
                        (0, tr.chipStandardShift),
                        (1, tr.chipOt21),
                        (2, tr.chipClearOut),
                      ],
                      onSelected: (idx) => setModalState(() {
                        if (idx == 0) {
                          inCtrl.text = controller.settings.shiftAMIn;
                          outCtrl.text = controller.settings.shiftPMOut;
                          breakCtrl.text =
                              '${Pay.shiftBreakMinutes(controller.settings)}';
                        } else if (idx == 1) {
                          inCtrl.text = controller.settings.shiftAMIn;
                          outCtrl.text = '21:00';
                          breakCtrl.text =
                              '${Pay.shiftBreakMinutes(controller.settings)}';
                        } else {
                          outCtrl.text = '';
                        }
                        errorMsg = null;
                      }),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tr.fieldType,
                      style: EfMono.tag(10, color: pal.ink2),
                    ),
                    const SizedBox(height: 6),
                    EfOptionGrid<DayType>(
                      columns: 3,
                      itemHeight: 34,
                      selected: dayType,
                      options: [
                        for (final t in DayType.values) (t, tr.dayTypeLabel(t)),
                      ],
                      onSelected: (t) => setModalState(() => dayType = t),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: pal.danger.withValues(alpha: 0.12),
                          border: Border.all(color: pal.danger, width: 1),
                        ),
                        child: Text(
                          errorMsg!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: pal.danger,
                          ),
                        ),
                      ),
                    ],
                    if (preview != null && preview.minutes > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: pal.subPanel,
                          border: Border.all(color: pal.rule, width: 1),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${tr.stripHours} ${Pay.durationText(preview.minutes)} · ${tr.stripOt} ${Pay.durationText(preview.otMinutes)}',
                              style: EfMono.num(12, weight: FontWeight.w600, color: pal.ink),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              color: preview.pay > 0 ? pal.signal : Colors.transparent,
                              child: Text(
                                Pay.money(preview.pay),
                                style: EfMono.num(
                                  14,
                                  weight: FontWeight.w800,
                                  color: preview.pay > 0 ? pal.onSignal : pal.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (record != null) ...[
                          SizedBox(
                            width: 104,
                            child: EfChamferButton(
                              label: tr.delete,
                              icon: Icons.delete_outline_sharp,
                              style: EfActionStyle.danger,
                              height: 44,
                              onTap: () {
                                controller.deleteRecord(record.id);
                                Navigator.pop(ctx);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: EfChamferButton(
                            label: tr.btnSaveRecord,
                            style: EfActionStyle.primary,
                            height: 44,
                            onTap: () {
                              final normDate =
                                  AppController.normalizeDateKey(dateCtrl.text);
                              if (normDate == null) {
                                setModalState(() => errorMsg = tr.errInvalidDate);
                                return;
                              }
                              final inT = inCtrl.text.trim();
                              final outT = outCtrl.text.trim();
                              if (Pay.toMinutes(inT) == null ||
                                  (outT.isNotEmpty && Pay.toMinutes(outT) == null)) {
                                setModalState(() => errorMsg = tr.errInvalidTime);
                                return;
                              }
                              final inMins = Pay.toMinutes(inT)!;
                              final cleanIn =
                                  '${Pay.pad2(inMins ~/ 60)}:${Pay.pad2(inMins % 60)}';
                              String? cleanOut;
                              if (outT.isNotEmpty) {
                                final outMins = Pay.toMinutes(outT)!;
                                cleanOut =
                                    '${Pay.pad2(outMins ~/ 60)}:${Pay.pad2(outMins % 60)}';
                              }
                              controller.upsertRecord(WorkRecord(
                                id: record?.id ??
                                    '${DateTime.now().millisecondsSinceEpoch}',
                                date: normDate,
                                inTime: cleanIn,
                                outTime: cleanOut,
                                breakMin: int.tryParse(breakCtrl.text) ?? 0,
                                otStartMin: Pay.toMinutes(otStartCtrl.text),
                                dayType: dayType,
                                note: noteCtrl.text.trim(),
                                auto: record?.auto ?? false,
                              ));
                              Navigator.pop(ctx);
                              messenger?.showSnackBar(
                                SnackBar(content: Text(tr.savedToast(normDate))),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _editorField(
  EndShiftColors c,
  String label,
  TextEditingController ctrl, {
  String? hint,
  TextInputType? keyboardType,
  IconData? suffixIcon,
  VoidCallback? onSuffixTap,
  ValueChanged<String>? onChanged,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: c.ink2,
        ),
      ),
      const SizedBox(height: 4),
      TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: EfMono.num(13.5, weight: FontWeight.w700, color: c.ink),
        decoration: InputDecoration(
          hintText: hint,
          suffixIcon: suffixIcon == null
              ? null
              : IconButton(
                  icon: Icon(suffixIcon, size: 17, color: c.ink),
                  onPressed: onSuffixTap,
                ),
        ),
      ),
    ],
  );
}

String _minToHM(int? min) {
  if (min == null) return '18:00';
  final h = min ~/ 60;
  final m = min % 60;
  return '${Pay.pad2(h)}:${Pay.pad2(m)}';
}
