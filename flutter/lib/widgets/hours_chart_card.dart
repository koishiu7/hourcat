/// 工时娘 · 工时分布 4 格卡 & 每日工时堆叠柱状图（还原 v1.4 经典图表体验）
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../logic/pay.dart';
import 'seaside_widgets.dart';

class HoursDistributionCard extends StatelessWidget {
  final Summary summary;
  const HoursDistributionCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final t = summary.totals;
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: '工时分布'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _statBox('总工时', Pay.durationText(t.minutes))),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  '加班合计',
                  Pay.durationText(t.otMinutes),
                  accent: t.otMinutes > 0 ? AppColors.coral : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _statBox('周末工时', Pay.durationText(t.weekendMinutes))),
              const SizedBox(width: 8),
              Expanded(child: _statBox('出勤天数', '${t.days} 天')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, {Color accent = AppColors.ink}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.paperTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class DailyHoursChartCard extends StatelessWidget {
  final Summary summary;
  const DailyHoursChartCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final p = summary.month.split('-');
    final year = int.parse(p[0]);
    final mon = int.parse(p[1]);
    final daysInMonth = DateTime(year, mon + 1, 0).day;

    final byDay = <int, RecordCalc>{};
    for (final (rec, calc) in summary.list) {
      final d = DateTime.tryParse(rec.date);
      if (d != null && d.year == year && d.month == mon) {
        byDay[d.day] = calc;
      }
    }

    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: '每日工时',
            trailing: Text(
              '单位：小时',
              style: const TextStyle(fontSize: 10, color: AppColors.inkSoft),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 132,
            child: CustomPaint(
              painter: _DailyBarsPainter(
                daysInMonth: daysInMonth,
                byDay: byDay,
              ),
              size: const Size(double.infinity, 132),
            ),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 14,
            children: [
              _BarLegend(AppColors.sea, '正常'),
              _BarLegend(AppColors.coral, '平日加班'),
              _BarLegend(AppColors.sky, '周末'),
              _BarLegend(AppColors.gold, '节假日'),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyBarsPainter extends CustomPainter {
  final int daysInMonth;
  final Map<int, RecordCalc> byDay;

  _DailyBarsPainter({required this.daysInMonth, required this.byDay});

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelH = 18.0;
    final chartH = size.height - bottomLabelH - 6;
    double maxHours = 10.0;
    for (final calc in byDay.values) {
      final h = calc.minutes / 60.0;
      if (h > maxHours) maxHours = h;
    }

    // 8h 基准参考虚线
    final refY = 6 + chartH * (1 - (8.0 / maxHours).clamp(0.0, 1.0));
    final refPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, refY), Offset(x + 3, refY), refPaint);
    }

    // 底部轴线
    final axisPaint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.3;
    final axisY = 6 + chartH;
    canvas.drawLine(Offset(0, axisY), Offset(size.width, axisY), axisPaint);

    final slotW = size.width / daysInMonth;
    final barW = (slotW * 0.68).clamp(3.0, 12.0);

    for (int day = 1; day <= daysInMonth; day++) {
      final xCenter = (day - 0.5) * slotW;
      final left = xCenter - barW / 2;
      final calc = byDay[day];

      if (calc != null && calc.minutes > 0) {
        final totalH = (calc.minutes / 60.0 / maxHours) * chartH;
        if (calc.type == DayType.workday) {
          final otH = (calc.otMinutes / 60.0 / maxHours) * chartH;
          final normalH = (totalH - otH).clamp(0.0, chartH);
          // 底部放加班珊瑚橙，上方放正常海水蓝（直观突出加班段）
          if (otH > 0) {
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTWH(left, axisY - otH, barW, otH),
                topLeft: normalH == 0 ? const Radius.circular(2) : Radius.zero,
                topRight: normalH == 0 ? const Radius.circular(2) : Radius.zero,
              ),
              Paint()..color = AppColors.coral,
            );
          }
          if (normalH > 0) {
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTWH(left, axisY - otH - normalH, barW, normalH),
                topLeft: const Radius.circular(2),
                topRight: const Radius.circular(2),
              ),
              Paint()..color = AppColors.sea,
            );
          }
        } else {
          final barColor =
              calc.type == DayType.holiday ? AppColors.gold : AppColors.sky;
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(left, axisY - totalH, barW, totalH),
              topLeft: const Radius.circular(2),
              topRight: const Radius.circular(2),
            ),
            Paint()..color = barColor,
          );
        }
      } else {
        // 无记录日浅短横线
        canvas.drawLine(
          Offset(left + 1, axisY - 2),
          Offset(left + barW - 1, axisY - 2),
          Paint()
            ..color = AppColors.line
            ..strokeWidth = 1.5,
        );
      }

      if (day == 1 || day % 5 == 0 || day == daysInMonth) {
        final tp = TextPainter(
          text: TextSpan(
            text: '$day',
            style: const TextStyle(fontSize: 9.5, color: AppColors.inkSoft),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(xCenter - tp.width / 2, axisY + 4));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DailyBarsPainter oldDelegate) =>
      oldDelegate.daysInMonth != daysInMonth || oldDelegate.byDay != byDay;
}

class _BarLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _BarLegend(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: AppColors.ink, width: 0.9),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft)),
      ],
    );
  }
}
