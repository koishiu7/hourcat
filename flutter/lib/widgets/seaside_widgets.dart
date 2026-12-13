/// 工时娘 · 夏日海边基础视觉组件库
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';

/// 夏日海边天空蓝 → 沙滩米渐变 + 细腻点阵背景
class SeasideBackground extends StatelessWidget {
  final Widget child;
  const SeasideBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFE3F5FC),
                  Color(0xFFEFF9FD),
                  Color(0xFFFAF6EE),
                  AppColors.sand,
                ],
                stops: [0.0, 0.42, 0.78, 1.0],
              ),
            ),
            child: CustomPaint(painter: _DotGridPainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2E90C8).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    const step = 12.0;
    for (double y = 6; y < size.height; y += step) {
      for (double x = 6; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 墨线描边 + 零模糊硬阴影立体卡片（致敬工时娘海边漫画风格）
class SeasideCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final bool pinkGlow;
  final double shadowOffset;
  final VoidCallback? onTap;

  const SeasideCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.card,
    this.pinkGlow = false,
    this.shadowOffset = 3.5,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.ink, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink,
            offset: Offset(shadowOffset, shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.4),
        child: Stack(
          children: [
            if (pinkGlow)
              Positioned(
                top: -36,
                right: -28,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.pinkGlow.withValues(alpha: 0.55),
                        AppColors.pinkGlow.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: box,
      ),
    );
  }
}

/// 带按压位移反馈的墨线硬阴影主按钮
class SeasideButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onTap;
  final double height;

  const SeasideButton({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor = AppColors.sea,
    this.foregroundColor = Colors.white,
    this.onTap,
    this.height = 50,
  });

  @override
  State<SeasideButton> createState() => _SeasideButtonState();
}

class _SeasideButtonState extends State<SeasideButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final offset = _pressed ? 1.0 : 3.5;
    final shift = _pressed ? 2.5 : 0.0;

    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: widget.height,
        transform: Matrix4.translationValues(shift, shift, 0),
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.ink, width: 1.6),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink,
              offset: Offset(offset, offset),
              blurRadius: 0,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 18, color: widget.foregroundColor),
              const SizedBox(width: 8),
            ],
            Text(
              widget.label,
              style: TextStyle(
                color: widget.foregroundColor,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 模块小标题（蓝色小方块 + 深海藏青粗体）
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Color accent;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.accent = AppColors.sea,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: AppColors.ink, width: 1.2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              letterSpacing: 0.3,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// 连续分段工时进度条（正常工时海水蓝 + 加班工时珊瑚橙）
class SegmentedWorkBar extends StatelessWidget {
  final int normalMinutes;
  final int otMinutes;
  final int targetMinutes;

  const SegmentedWorkBar({
    super.key,
    required this.normalMinutes,
    required this.otMinutes,
    this.targetMinutes = 480,
  });

  @override
  Widget build(BuildContext context) {
    final total = normalMinutes + otMinutes;
    final capacity = (total > targetMinutes ? total : targetMinutes).clamp(60, 960);
    final normalRatio = (normalMinutes / capacity).clamp(0.0, 1.0);
    final otRatio = (otMinutes / capacity).clamp(0.0, 1.0 - normalRatio);

    return Container(
      height: 13,
      decoration: BoxDecoration(
        color: AppColors.paperTint,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.ink, width: 1.4),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2.6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return Stack(
              children: [
                Row(
                  children: [
                    if (normalRatio > 0)
                      Container(
                        width: w * normalRatio,
                        color: AppColors.sea,
                      ),
                    if (otRatio > 0)
                      Container(
                        width: w * otRatio,
                        color: AppColors.coral,
                      ),
                  ],
                ),
                // 细腻分段刻线，呼应像素感进度条
                Positioned.fill(
                  child: CustomPaint(painter: _BarTicksPainter()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BarTicksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    const segments = 24;
    final step = size.width / segments;
    for (var i = 1; i < segments; i++) {
      final x = i * step;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 通用月份切换条（支持上月 / 下月 / 一键回本月）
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
    final month = controller.state.month;
    final p = month.split('-');
    final year = int.parse(p[0]);
    final mon = int.parse(p[1]);
    final isCurrent = month == Pay.monthKey(DateTime.now());

    return Row(
      children: [
        _navBtn(Icons.chevron_left, () => controller.shiftMonth(-1)),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$year年$mon月',
                  style: TextStyle(
                    fontSize: compact ? 15 : 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                if (!isCurrent) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: controller.jumpToCurrentMonth,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.seaLight,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.ink, width: 1.1),
                      ),
                      child: const Text(
                        '本月',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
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
        _navBtn(Icons.chevron_right, () => controller.shiftMonth(1)),
      ],
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: compact ? 30 : 34,
        height: compact ? 30 : 34,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.ink, width: 1.3),
        ),
        child: Icon(icon, size: compact ? 18 : 20, color: AppColors.ink),
      ),
    );
  }
}

/// 通用补记 / 编辑工时记录弹层（修复 ChoiceChip 状态同步 + 集成原生日期/时间选择器）
Future<void> showRecordEditorSheet(
  BuildContext context,
  AppController controller, {
  WorkRecord? record,
  String? initialDate,
}) {
  final defaultDate = record?.date ?? initialDate ?? Pay.dateKey(DateTime.now());
  final dateCtrl = TextEditingController(text: defaultDate);
  final inCtrl = TextEditingController(text: record?.inTime ?? controller.settings.shiftAMIn);
  final outCtrl = TextEditingController(text: record?.outTime ?? '');
  final breakCtrl = TextEditingController(
    text: '${record?.breakMin ?? Pay.shiftBreakMinutes(controller.settings)}',
  );
  final otStartCtrl = TextEditingController(
    text: _minToHM(record?.otStartMin ?? controller.settings.otStartMin),
  );
  final noteCtrl = TextEditingController(text: record?.note ?? '');
  var dayType = record?.dayType ?? CalendarData.typeOf(defaultDate);

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      side: BorderSide(color: AppColors.ink, width: 1.6),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          // 实时计算预览
          final previewRec = WorkRecord(
            id: record?.id ?? 'preview',
            date: dateCtrl.text.trim().isEmpty ? defaultDate : dateCtrl.text.trim(),
            inTime: inCtrl.text.trim(),
            outTime: outCtrl.text.trim().isEmpty ? null : outCtrl.text.trim(),
            breakMin: int.tryParse(breakCtrl.text) ?? 0,
            otStartMin: Pay.toMinutes(otStartCtrl.text),
            dayType: dayType,
          );
          final preview = previewRec.outTime != null
              ? Pay.calcRecord(
                  previewRec,
                  controller.settings,
                  dayTypeResolver: CalendarData.typeOf,
                )
              : null;

          Future<void> pickDate() async {
            final init = DateTime.tryParse(dateCtrl.text.trim()) ?? DateTime.now();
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
              });
            }
          }

          Future<void> pickTime(TextEditingController target) async {
            final mins = Pay.toMinutes(target.text) ?? (18 * 60);
            final picked = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay(hour: (mins ~/ 60) % 24, minute: mins % 60),
            );
            if (picked != null) {
              setModalState(() {
                target.text = '${Pay.pad2(picked.hour)}:${Pay.pad2(picked.minute)}';
              });
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 18,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        record == null ? '补记工时' : '修改记录',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.ink),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _editorField(
                    '日期',
                    dateCtrl,
                    hint: 'YYYY-MM-DD',
                    suffixIcon: Icons.calendar_today_outlined,
                    onSuffixTap: pickDate,
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _editorField(
                          '上班时间',
                          inCtrl,
                          hint: '07:50',
                          suffixIcon: Icons.access_time,
                          onSuffixTap: () => pickTime(inCtrl),
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _editorField(
                          '下班（留空=进行中）',
                          outCtrl,
                          hint: '21:00',
                          suffixIcon: Icons.access_time,
                          onSuffixTap: () => pickTime(outCtrl),
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _editorField(
                          '休息（分钟）',
                          breakCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _editorField(
                          '加班起点',
                          otStartCtrl,
                          hint: '18:00',
                          suffixIcon: Icons.schedule,
                          onSuffixTap: () => pickTime(otStartCtrl),
                          onChanged: (_) => setModalState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _editorField('备注', noteCtrl, hint: '例如：加急出货、调休、请假 2 小时'),
                  const SizedBox(height: 12),
                  // 快捷操作
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.schedule, size: 16, color: AppColors.sea),
                        label: const Text('套用标准班次'),
                        onPressed: () => setModalState(() {
                          inCtrl.text = controller.settings.shiftAMIn;
                          outCtrl.text = controller.settings.shiftPMOut;
                          breakCtrl.text = '${Pay.shiftBreakMinutes(controller.settings)}';
                        }),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.nights_stay_outlined, size: 16, color: AppColors.coral),
                        label: const Text('套用加班到21:00'),
                        onPressed: () => setModalState(() {
                          inCtrl.text = controller.settings.shiftAMIn;
                          outCtrl.text = '21:00';
                          breakCtrl.text = '${Pay.shiftBreakMinutes(controller.settings)}';
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 日期类型
                  Row(
                    children: [
                      const Text(
                        '类型：',
                        style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
                      ),
                      const SizedBox(width: 4),
                      for (final t in DayType.values) ...[
                        ChoiceChip(
                          label: Text(t.label),
                          selected: dayType == t,
                          onSelected: (_) => setModalState(() => dayType = t),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  if (preview != null && preview.minutes > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.paperTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '工时 ${Pay.durationText(preview.minutes)} · 加班 ${Pay.durationText(preview.otMinutes)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            Pay.money(preview.pay),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coral,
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
                        OutlinedButton.icon(
                          onPressed: () {
                            controller.deleteRecord(record.id);
                            Navigator.pop(ctx);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger, width: 1.4),
                          ),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('删除'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: SeasideButton(
                          label: '保存记录',
                          height: 46,
                          onTap: () {
                            final date = dateCtrl.text.trim();
                            final inT = inCtrl.text.trim();
                            final outT = outCtrl.text.trim();
                            if (date.isEmpty || inT.isEmpty) return;
                            controller.upsertRecord(WorkRecord(
                              id: record?.id ?? '${DateTime.now().millisecondsSinceEpoch}',
                              date: date,
                              inTime: inT,
                              outTime: outT.isEmpty ? null : outT,
                              breakMin: int.tryParse(breakCtrl.text) ?? 0,
                              otStartMin: Pay.toMinutes(otStartCtrl.text),
                              dayType: dayType,
                              note: noteCtrl.text.trim(),
                              auto: record?.auto ?? false,
                            ));
                            Navigator.pop(ctx);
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
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.inkSoft,
        ),
      ),
      const SizedBox(height: 4),
      TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          suffixIcon: suffixIcon == null
              ? null
              : IconButton(
                  icon: Icon(suffixIcon, size: 18, color: AppColors.sea),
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
