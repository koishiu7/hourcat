/// EndShift v3.2 · 终末地编号工时分布列表 & 分段柱状图（修复 30/31 X轴重叠）
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../logic/pay.dart';
import '../logic/i18n.dart';
import 'endfield_widgets.dart';

/// 编号化数据列：工时分布（01 / 02 / 03 / 04）
class HoursDistributionCard extends StatelessWidget {
  final Summary summary;
  const HoursDistributionCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final tr = S.of(context);
    final t = summary.totals;

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(en: 'HOURS BREAKDOWN', title: tr.hoursDistTitle),
          const SizedBox(height: 10),
          EfIndexedRow(
            index: 1,
            label: tr.totalHoursLabel,
            value: Pay.durationText(t.minutes),
            showTopBorder: true,
          ),
          EfIndexedRow(
            index: 2,
            label: tr.totalOt,
            value: Pay.durationText(t.otMinutes),
            highlight: t.otMinutes > 0,
          ),
          EfIndexedRow(
            index: 3,
            label: tr.weekendHoursLabel,
            value: Pay.durationText(t.weekendMinutes),
          ),
          EfIndexedRow(
            index: 4,
            label: tr.attendanceDays,
            value: tr.en ? '${t.days} d' : '${t.days} 天',
          ),
        ],
      ),
    );
  }
}

/// 每日工时分段柱状图（硬朗分段方块风格 + 均匀无重叠 X 轴刻度）
class DailyHoursChartCard extends StatelessWidget {
  final Summary summary;
  const DailyHoursChartCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final tr = S.of(context);
    final parts = summary.month.split('-');
    final year = int.parse(parts[0]);
    final mon = int.parse(parts[1]);
    final daysInMonth = DateTime(year, mon + 1, 0).day;

    final byDay = <int, RecordCalc>{};
    for (final (rec, calc) in summary.list) {
      final d = DateTime.tryParse(rec.date);
      if (d != null && d.year == year && d.month == mon) {
        byDay[d.day] = calc;
      }
    }

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(
            en: 'DAILY TIMELINE',
            title: tr.dailyChartTitle,
            trailing: Text(
              tr.dailyChartRef,
              style: EfMono.tag(9.5, color: c.ink2, letterSpacing: 0.4),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 142,
            child: CustomPaint(
              painter: _SteppedDailyBarsPainter(
                daysInMonth: daysInMonth,
                byDay: byDay,
                colors: c,
              ),
              size: const Size(double.infinity, 142),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _BarLegend(c.ink, tr.normalLabel, c),
              _BarLegend(c.signal, tr.weekdayOtRow, c),
              _BarLegend(c.ink2, tr.en ? 'Weekend / Holiday' : '周末 / 节假日', c),
            ],
          ),
        ],
      ),
    );
  }
}

class _SteppedDailyBarsPainter extends CustomPainter {
  final int daysInMonth;
  final Map<int, RecordCalc> byDay;
  final EndShiftColors colors;

  _SteppedDailyBarsPainter({
    required this.daysInMonth,
    required this.byDay,
    required this.colors,
  });

  /// 均匀且绝不重叠的 X 轴刻度集合（避免 30 与 31 重叠成 3031）
  Set<int> _tickDays() {
    if (daysInMonth == 31) {
      // 1, 5, 10, 15, 20, 25, 31（跳过 30 避免与 31 碰撞）
      return const {1, 5, 10, 15, 20, 25, 31};
    }
    if (daysInMonth == 30) {
      return const {1, 5, 10, 15, 20, 25, 30};
    }
    // 28 or 29 day month
    return {1, 5, 10, 15, 20, 25, daysInMonth};
  }

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelH = 20.0;
    const topPad = 6.0;
    final chartH = size.height - bottomLabelH - topPad;

    double maxHours = 12.0;
    for (final calc in byDay.values) {
      final h = calc.minutes / 60.0;
      if (h > maxHours) maxHours = h.ceilToDouble();
    }

    // 8h 基准虚线
    final refY = topPad + chartH * (1 - (8.0 / maxHours).clamp(0.0, 1.0));
    final refPaint = Paint()
      ..color = colors.rule
      ..strokeWidth = 1.0;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, refY), Offset(x + 3, refY), refPaint);
    }

    // X 轴底线
    final axisY = topPad + chartH;
    canvas.drawLine(
      Offset(0, axisY),
      Offset(size.width, axisY),
      Paint()
        ..color = colors.ink2
        ..strokeWidth = 1.0,
    );

    final slotW = size.width / daysInMonth;
    final barW = (slotW * 0.66).clamp(3.0, 9.0);
    const blockH = 5.0;
    const blockGap = 2.0;
    final maxBlocks = (chartH / (blockH + blockGap)).floor().clamp(4, 24);

    final ticks = _tickDays();
    double lastLabelRight = -100.0;

    for (int day = 1; day <= daysInMonth; day++) {
      final xCenter = (day - 0.5) * slotW;
      final left = xCenter - barW / 2;
      final calc = byDay[day];

      if (calc != null && calc.minutes > 0) {
        final totalBlocks =
            ((calc.minutes / 60.0 / maxHours) * maxBlocks).ceil().clamp(1, maxBlocks);
        final otBlocks = calc.otMinutes > 0
            ? ((calc.otMinutes / 60.0 / maxHours) * maxBlocks)
                .ceil()
                .clamp(1, totalBlocks)
            : 0;
        final stdBlocks = (totalBlocks - otBlocks).clamp(0, maxBlocks);

        for (int b = 0; b < totalBlocks; b++) {
          final blockBottom = axisY - 2 - b * (blockH + blockGap);
          final blockTop = blockBottom - blockH;
          if (blockTop < topPad) break;

          Color blockColor;
          if (calc.type != DayType.workday) {
            // 周末/节假日全部视为加班段，顶部高亮单亮色，底部深灰区分
            blockColor = b >= (totalBlocks - otBlocks) ? colors.signal : colors.ink2;
          } else {
            blockColor = b < stdBlocks ? colors.ink : colors.signal;
          }

          canvas.drawRect(
            Rect.fromLTWH(left, blockTop, barW, blockH),
            Paint()..color = blockColor,
          );
        }
      } else {
        // 无记录日：极细工业底标
        canvas.drawRect(
          Rect.fromLTWH(left, axisY - 3, barW, 1.5),
          Paint()..color = colors.rule,
        );
      }

      // 绘制 X 轴刻度（带防重叠像素间距校验）
      if (ticks.contains(day)) {
        // 小刻度线
        canvas.drawLine(
          Offset(xCenter, axisY),
          Offset(xCenter, axisY + 3),
          Paint()
            ..color = colors.ink2
            ..strokeWidth = 1.0,
        );

        final tp = TextPainter(
          text: TextSpan(
            text: '$day',
            style: EfMono.tag(9.5, color: colors.ink2, letterSpacing: 0.2),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        // 边缘自动夹紧，防止首尾越界
        final rawX = xCenter - tp.width / 2;
        final drawX = rawX.clamp(0.0, size.width - tp.width);
        if (drawX >= lastLabelRight + 4) {
          tp.paint(canvas, Offset(drawX, axisY + 5));
          lastLabelRight = drawX + tp.width;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SteppedDailyBarsPainter oldDelegate) =>
      oldDelegate.daysInMonth != daysInMonth ||
      oldDelegate.byDay != byDay ||
      oldDelegate.colors != colors;
}

class _BarLegend extends StatelessWidget {
  final Color color;
  final String label;
  final EndShiftColors colors;
  const _BarLegend(this.color, this.label, this.colors);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: colors.rule, width: 0.5),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: colors.ink2,
          ),
        ),
      ],
    );
  }
}
