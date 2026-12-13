/// 工时娘 v3.0 · 终末地工业秩序感 × 清透玻璃基础视觉组件库
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/i18n.dart';

/// Z0 晴空 / 夜航玻璃舞台背景（渐变底 + 24px 工业坐标细网格 + 可选水纹字与背光）
class GlassStageBackground extends StatelessWidget {
  final Widget child;
  final bool showHeroBackdrop;
  final String? coordLabel;

  const GlassStageBackground({
    super.key,
    required this.child,
    this.showHeroBackdrop = false,
    this.coordLabel,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: p.bgGradient,
                stops: const [0.0, 0.42, 0.76, 1.0],
              ),
            ),
            child: CustomPaint(
              painter: _CoordGridPainter(gridColor: p.gridLine),
            ),
          ),
        ),
        if (showHeroBackdrop) ...[
          // 右上角立绘背光光晕
          Positioned(
            top: 40,
            right: -36,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: p.isDark
                        ? [
                            const Color(0xFF38BDF8).withValues(alpha: 0.30),
                            const Color(0xFF8B5CF6).withValues(alpha: 0.18),
                            Colors.transparent,
                          ]
                        : [
                            const Color(0xFF60A5FA).withValues(alpha: 0.36),
                            const Color(0xFFA78BFA).withValues(alpha: 0.14),
                            Colors.transparent,
                          ],
                    stops: const [0.0, 0.52, 0.78],
                  ),
                ),
              ),
            ),
          ),
          // 左上角超大极淡终末地水纹字
          Positioned(
            left: 14,
            top: 72,
            child: IgnorePointer(
              child: Text(
                'SHIFT\n24H',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  height: 0.94,
                  letterSpacing: -2.0,
                  color: p.watermark,
                ),
              ),
            ),
          ),
          if (coordLabel != null)
            Positioned(
              left: 18,
              top: 204,
              child: IgnorePointer(
                child: Text(
                  coordLabel!,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: p.inkSoft.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ),
        ],
        child,
      ],
    );
  }
}

class _CoordGridPainter extends CustomPainter {
  final Color gridColor;
  const _CoordGridPainter({required this.gridColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoordGridPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor;
}

/// 真·毛玻璃卡片（BackdropFilter + 1px 玻璃高光描边 + 柔和景深阴影）
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;
  final bool strong;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.blur = 18,
    this.strong = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final surface = Container(
      decoration: BoxDecoration(
        color: strong ? p.glassFillStrong : p.glassFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.glassBorder, width: 1.0),
      ),
      child: Padding(padding: padding, child: child),
    );

    final content = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.glassShadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: onTap == null
              ? surface
              : Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(radius),
                    child: surface,
                  ),
                ),
        ),
      ),
    );

    return content;
  }
}

/// 晴空蓝紫渐变主按钮（采用标准 Material InkWell，确保在滚动容器与底部弹层内 100% 稳定触发点击）
class GlassGradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;
  final List<Color>? colors;

  const GlassGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.height = 48,
    this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final grad = colors ?? p.ctaGradient;

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: grad.first.withValues(alpha: p.isDark ? 0.35 : 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: grad),
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 次要玻璃按钮
class GlassSubButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;
  final Color? textColor;

  const GlassSubButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.height = 48,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: p.glassSubFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.glassBorder, width: 1.0),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: textColor ?? p.ink),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  color: textColor ?? p.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 终末地工业风格模块小标题（指示光点 + 粗体标题 + 英文微标签）
class HudSectionHeader extends StatelessWidget {
  final String title;
  final String? code;
  final Widget? trailing;
  final Color? accent;

  const HudSectionHeader({
    super.key,
    required this.title,
    this.code,
    this.trailing,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final dotColor = accent ?? p.primary;
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: dotColor.withValues(alpha: 0.55),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: p.ink,
            letterSpacing: 0.2,
          ),
        ),
        if (code != null) ...[
          const SizedBox(width: 6),
          Text(
            '// $code',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: p.inkSoft.withValues(alpha: 0.75),
            ),
          ),
        ],
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// 清透玻璃双段工时进度条（正常工时蓝紫渐变 + 加班珊瑚粉）
class GlassWorkProgressBar extends StatelessWidget {
  final int normalMinutes;
  final int otMinutes;
  final int targetMinutes;

  const GlassWorkProgressBar({
    super.key,
    required this.normalMinutes,
    required this.otMinutes,
    this.targetMinutes = 480,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final total = normalMinutes + otMinutes;
    final capacity = (total > targetMinutes ? total : targetMinutes).clamp(60, 960);
    final normalRatio = (normalMinutes / capacity).clamp(0.0, 1.0);
    final otRatio = (otMinutes / capacity).clamp(0.0, 1.0 - normalRatio);

    return Container(
      height: 9,
      decoration: BoxDecoration(
        color: p.isDark
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFF0F172A).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return Row(
              children: [
                if (normalRatio > 0)
                  Container(
                    width: w * normalRatio,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: p.ctaGradient),
                    ),
                  ),
                if (otRatio > 0)
                  Container(
                    width: w * otRatio,
                    color: p.otAccent,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 通用玻璃月份切换条
class MonthNavigator extends StatelessWidget {
  final AppController controller;
  final bool compact;

  const MonthNavigator({
    super.key,
    required this.controller,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final tr = S.of(context);
    final month = controller.state.month;
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final mon = int.parse(parts[1]);
    final isCurrent = month == Pay.monthKey(DateTime.now());

    return Row(
      children: [
        _navBtn(p, Icons.chevron_left_rounded, () => controller.shiftMonth(-1)),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr.monthTitle(year, mon),
                  style: TextStyle(
                    fontSize: compact ? 15 : 17,
                    fontWeight: FontWeight.w800,
                    color: p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (!isCurrent) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: controller.jumpToCurrentMonth,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.primary.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        tr.thisMonth,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: p.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _navBtn(p, Icons.chevron_right_rounded, () => controller.shiftMonth(1)),
      ],
    );
  }

  Widget _navBtn(GlassPalette p, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: compact ? 32 : 36,
        height: compact ? 32 : 36,
        decoration: BoxDecoration(
          color: p.glassFill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.glassBorder),
        ),
        child: Icon(icon, size: compact ? 19 : 21, color: p.ink),
      ),
    );
  }
}

/// 强制 24 小时制中文时间选择器辅助函数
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

/// 通用补记 / 编辑工时记录弹层（严格 24 小时制 + 双语 + 校验提示 + 智能默认下班时间）
Future<void> showRecordEditorSheet(
  BuildContext context,
  AppController controller, {
  WorkRecord? record,
  String? initialDate,
}) {
  final p = GlassPalette.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final now = DateTime.now();
  final fallbackDate = controller.state.month == Pay.monthKey(now)
      ? Pay.dateKey(now)
      : '${controller.state.month}-01';
  final defaultDate = record?.date ?? initialDate ?? fallbackDate;

  final dateCtrl = TextEditingController(text: defaultDate);
  final inCtrl = TextEditingController(text: record?.inTime ?? controller.settings.shiftAMIn);
  // 新增补记时默认填标准下班时间，避免误存为 0 分钟未下班记录；编辑既有记录时保留原值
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
    backgroundColor: p.sheetBg,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      side: BorderSide(color: p.glassBorder, width: 1.0),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final pal = GlassPalette.of(ctx);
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

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: pal.inkSoft.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        record == null ? tr.sheetAddTitle : tr.sheetEditTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: pal.inkSoft),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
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
                          suffixIcon: Icons.access_time_rounded,
                          onSuffixTap: () => pickTime(inCtrl, 7 * 60 + 50),
                          onChanged: (_) => setModalState(() => errorMsg = null),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _editorField(
                          pal,
                          tr.fieldClockOut,
                          outCtrl,
                          hint: '21:00',
                          suffixIcon: Icons.access_time_rounded,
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
                      const SizedBox(width: 12),
                      Expanded(
                        child: _editorField(
                          pal,
                          tr.fieldOtStart,
                          otStartCtrl,
                          hint: '18:00',
                          suffixIcon: Icons.schedule_rounded,
                          onSuffixTap: () => pickTime(otStartCtrl, 18 * 60),
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _editorField(pal, tr.fieldNote, noteCtrl, hint: tr.fieldNoteHint),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: Icon(Icons.schedule_rounded, size: 15, color: pal.primary),
                        label: Text(tr.chipStandardShift),
                        onPressed: () => setModalState(() {
                          inCtrl.text = controller.settings.shiftAMIn;
                          outCtrl.text = controller.settings.shiftPMOut;
                          breakCtrl.text = '${Pay.shiftBreakMinutes(controller.settings)}';
                          errorMsg = null;
                        }),
                      ),
                      ActionChip(
                        avatar: Icon(Icons.nights_stay_outlined, size: 15, color: pal.otAccent),
                        label: Text(tr.chipOt21),
                        onPressed: () => setModalState(() {
                          inCtrl.text = controller.settings.shiftAMIn;
                          outCtrl.text = '21:00';
                          breakCtrl.text = '${Pay.shiftBreakMinutes(controller.settings)}';
                          errorMsg = null;
                        }),
                      ),
                      ActionChip(
                        avatar: Icon(Icons.clear_rounded, size: 15, color: pal.inkSoft),
                        label: Text(tr.chipClearOut),
                        onPressed: () => setModalState(() {
                          outCtrl.text = '';
                          errorMsg = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('${tr.fieldType}：',
                          style: TextStyle(fontSize: 12.5, color: pal.inkSoft)),
                      for (final t in DayType.values)
                        ChoiceChip(
                          label: Text(tr.dayTypeLabel(t)),
                          selected: dayType == t,
                          onSelected: (_) => setModalState(() => dayType = t),
                        ),
                    ],
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: pal.dangerAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: pal.dangerAccent.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        errorMsg!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pal.dangerAccent,
                        ),
                      ),
                    ),
                  ],
                  if (preview != null && preview.minutes > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: pal.glassSubFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pal.glassBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${tr.stripHours} ${Pay.durationText(preview.minutes)} · ${tr.stripOt} ${Pay.durationText(preview.otMinutes)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: pal.ink,
                            ),
                          ),
                          Text(
                            Pay.money(preview.pay),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: pal.otAccent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (record != null) ...[
                        GlassSubButton(
                          label: tr.delete,
                          icon: Icons.delete_outline_rounded,
                          textColor: pal.dangerAccent,
                          height: 46,
                          onTap: () {
                            controller.deleteRecord(record.id);
                            Navigator.pop(ctx);
                          },
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: GlassGradientButton(
                          label: tr.btnSaveRecord,
                          height: 46,
                          onTap: () {
                            final normDate = AppController.normalizeDateKey(dateCtrl.text);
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
                              id: record?.id ?? '${DateTime.now().millisecondsSinceEpoch}',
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
          );
        },
      );
    },
  );
}

Widget _editorField(
  GlassPalette p,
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
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: p.inkSoft,
        ),
      ),
      const SizedBox(height: 4),
      TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        onChanged: onChanged,
        style: TextStyle(color: p.ink, fontSize: 14, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          suffixIcon: suffixIcon == null
              ? null
              : IconButton(
                  icon: Icon(suffixIcon, size: 18, color: p.primary),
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
